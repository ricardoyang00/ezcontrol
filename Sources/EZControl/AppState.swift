import AppKit
import EZControlCore
import ServiceManagement

/// Everything the popover shows: control on/off, pairing info and settings.
@MainActor
final class AppState: ObservableObject {
    @Published private(set) var enabled = false
    @Published private(set) var code = ""
    @Published private(set) var url: String?
    @Published private(set) var clients = 0
    @Published private(set) var error: String?
    @Published private(set) var accessibilityTrusted = MouseController.ensureAccessibility(prompt: false)

    // Settings (mirrored from SettingsStore so SwiftUI updates).
    @Published var enableAtLaunch: Bool { didSet { settings.enableAtLaunch = enableAtLaunch } }
    @Published var reverseScroll: Bool { didSet { settings.reverseScroll = reverseScroll; mouse.reverseScroll = reverseScroll } }
    @Published var keepSameCode: Bool {
        didSet { settings.setKeepSameCode(keepSameCode, currentCode: enabled ? code : nil) }
    }
    @Published private(set) var port: UInt16
    @Published private(set) var launchAtLogin = SMAppService.mainApp.status == .enabled
    @Published private(set) var settingsError: String?
    @Published var appearance: ThemeChoice { didSet { settings.appearance = appearance; themeChanged() } }
    @Published var logoStyle: ThemeChoice { didSet { settings.logoStyle = logoStyle; themeChanged() } }
    @Published var laserColor: LaserColor {
        didSet {
            guard laserColor != oldValue else { return }
            settings.laserColor = laserColor
            laserOverlay.color = laserColor
            themeChanged()
        }
    }
    @Published private(set) var systemIsDark = AppState.isSystemDark()
    @Published private(set) var logo: NSImage?

    /// Called when the popover's appearance should change.
    var onAppearanceChanged: ((ThemeChoice) -> Void)?
    private var appearanceObservation: NSKeyValueObservation?

    var onEnabledChanged: ((Bool) -> Void)?
    let updater = Updater()

    private let settings = SettingsStore()
    private let mouse = MouseController()
    private let laserOverlay = LaserOverlay()
    private lazy var input = InputRouter(mouse: mouse, laser: laserOverlay)
    private var server: ControlServer?
    private var trustTimer: Timer?
    private var prefsTimer: Timer?
    @Published private(set) var trackpadPrefs = TrackpadPrefs.current()
    private var promptedForAccessibility = false

    init() {
        enableAtLaunch = settings.enableAtLaunch
        reverseScroll = settings.reverseScroll
        keepSameCode = settings.keepSameCode
        port = settings.port
        mouse.reverseScroll = settings.reverseScroll
        mouse.prefs = TrackpadPrefs.current()
        appearance = settings.appearance
        logoStyle = settings.logoStyle
        laserColor = settings.laserColor
        laserOverlay.color = settings.laserColor
        // NSApp's appearance follows the system because we never override it (only the popover's).
        appearanceObservation = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in
            Task { @MainActor in
                guard let self else { return }
                self.systemIsDark = AppState.isSystemDark()
                self.themeChanged()
            }
        }
        themeChanged()
    }

    private static func isSystemDark() -> Bool {
        NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    /// Re-renders the logo, re-themes the popover and tells phones.
    private func themeChanged() {
        let resolved = logoStyle.resolved(systemIsDark: systemIsDark)
        logo = IconRenderer.image(resolved, points: 64)
        if let logo { NSApp.applicationIconImage = logo }
        applyBundleIcon(resolved)
        onAppearanceChanged?(appearance)
        server?.setTheme(ui: appearance, logo: logoStyle, laser: laserColor)
    }

    private var appliedBundleIcon: ResolvedTheme?

    /// The app is menu-bar only, so `applicationIconImage` (the Dock tile) is never seen. Finder,
    /// Launchpad, Spotlight and Login Items show the bundle's icon, so set a custom one there.
    /// The bundled AppIcon.icns is the light logo: light removes the custom icon (keeping the
    /// bundle clean for strict signature checks), dark sets it.
    private func applyBundleIcon(_ theme: ResolvedTheme) {
        guard theme != appliedBundleIcon else { return }
        let path = Bundle.main.bundlePath
        guard path.hasSuffix(".app") else { return } // `swift run` has no bundle
        let image = theme == .dark ? IconRenderer.image(.dark, points: 512) : nil
        if NSWorkspace.shared.setIcon(image, forFile: path, options: []) {
            appliedBundleIcon = theme
        }
    }

    func setEnabled(_ on: Bool) { on ? enable() : disable() }

    func enable() {
        guard !enabled else { return }
        error = nil
        // Show the system prompt at most once per launch; after that the popover's warning
        // and "Open Settings" button are enough.
        accessibilityTrusted = MouseController.ensureAccessibility(prompt: !promptedForAccessibility)
        promptedForAccessibility = true
        let pairing = PairingSession(code: settings.pairingCode())
        let server = ControlServer(port: port, pairing: pairing, sink: input)
        server.onClientsChanged = { [weak self] n in Task { @MainActor in self?.clients = n } }
        do {
            try server.start()
        } catch {
            self.error = "\(error.localizedDescription). Try another port in Settings."
            return
        }
        self.server = server
        server.setTheme(ui: appearance, logo: logoStyle, laser: laserColor)
        server.setTrackpadPrefs(trackpadPrefs)
        code = pairing.code
        refreshAddress()
        enabled = true
        startTrustPolling()
        startPrefsPolling()
        onEnabledChanged?(true)
    }

    func disable() {
        guard enabled else { return }
        server?.stop()
        server = nil
        input.handle(.laser(on: false)) // never leave a dot on screen
        enabled = false
        clients = 0
        code = ""
        trustTimer?.invalidate()
        prefsTimer?.invalidate()
        onEnabledChanged?(false)
    }

    // MARK: - Settings

    func setPort(_ newPort: Int) {
        settings.port = UInt16(clamping: newPort)
        port = settings.port
        settingsError = (1024...65535).contains(newPort) ? nil : "Port must be 1024–65535. Using \(port)."
        restartIfEnabled()
    }

    func newPairingCode() {
        settings.resetSavedCode()
        restartIfEnabled()
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            settingsError = nil
        } catch {
            settingsError = "Couldn't change login item: \(error.localizedDescription)"
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func restartIfEnabled() {
        guard enabled else { return }
        disable()
        enable()
    }

    // MARK: - Helpers

    func refreshAddress() {
        url = preferredLANAddress(localIPv4Addresses()).map { controllerURL(host: $0, port: port) }
    }

    func openAccessibilitySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    func openTrackpadSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Trackpad-Settings.extension")!)
    }

    /// Gestures follow System Settings → Trackpad; pick up changes while control is on.
    private func startPrefsPolling() {
        refreshTrackpadPrefs()
        prefsTimer?.invalidate()
        prefsTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshTrackpadPrefs() }
        }
    }

    private func refreshTrackpadPrefs() {
        let prefs = TrackpadPrefs.current()
        guard prefs != trackpadPrefs else { return }
        trackpadPrefs = prefs
        mouse.prefs = prefs
        server?.setTrackpadPrefs(prefs)
    }

    /// Accessibility can be granted while we run; poll so the warning disappears on its own.
    private func startTrustPolling() {
        trustTimer?.invalidate()
        guard !accessibilityTrusted else { return }
        trustTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.accessibilityTrusted = MouseController.ensureAccessibility(prompt: false)
                if self.accessibilityTrusted { self.trustTimer?.invalidate() }
            }
        }
    }
}
