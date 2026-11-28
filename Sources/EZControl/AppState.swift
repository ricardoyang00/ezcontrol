import AppKit
import EZControlCore

/// Everything the popover shows, plus enable/disable.
@MainActor
final class AppState: ObservableObject {
    @Published private(set) var enabled = false
    @Published private(set) var code = ""
    @Published private(set) var url: String?
    @Published private(set) var clients = 0
    @Published private(set) var error: String?
    @Published private(set) var accessibilityTrusted = MouseController.ensureAccessibility(prompt: false)

    let port: UInt16 = 8765
    var onEnabledChanged: ((Bool) -> Void)?

    private let mouse = MouseController()
    private var server: ControlServer?
    private var trustTimer: Timer?
    private var promptedForAccessibility = false

    func toggle() { enabled ? disable() : enable() }

    func enable() {
        error = nil
        // Show the system prompt at most once per launch; after that the popover's warning
        // and "Open Settings" button are enough.
        accessibilityTrusted = MouseController.ensureAccessibility(prompt: !promptedForAccessibility)
        promptedForAccessibility = true
        let pairing = PairingSession()
        let server = ControlServer(port: port, pairing: pairing, sink: mouse)
        server.onClientsChanged = { [weak self] n in Task { @MainActor in self?.clients = n } }
        do {
            try server.start()
        } catch {
            self.error = "\(error.localizedDescription). Is another copy of EZControl running?"
            return
        }
        self.server = server
        code = pairing.code
        refreshAddress()
        enabled = true
        startTrustPolling()
        onEnabledChanged?(true)
    }

    func disable() {
        server?.stop()
        server = nil
        enabled = false
        clients = 0
        code = ""
        trustTimer?.invalidate()
        onEnabledChanged?(false)
    }

    func refreshAddress() {
        url = preferredLANAddress(localIPv4Addresses()).map { controllerURL(host: $0, port: port) }
    }

    func openAccessibilitySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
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
