import AppKit
import EZControlCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let state = AppState()
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private lazy var hosting = NSHostingController(rootView: PairingView(state: state))
    private var popoverClosedAt = Date.distantPast

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = StatusIcon.image(active: false)
            button.target = self
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = "EZControl"
        }
        popover.behavior = .transient // clicking outside closes it; control stays as it is
        popover.delegate = self
        hosting.sizingOptions = .preferredContentSize // popover follows content (settings page, warnings)
        popover.contentViewController = hosting
        state.onEnabledChanged = { [weak self] on in self?.enabledChanged(on) }
        state.onAppearanceChanged = { [weak self] choice in self?.applyAppearance(choice) }
        applyAppearance(state.appearance)
        if state.enableAtLaunch { state.enable() }
    }

    /// Quitting always switches control off so the port is closed and phones disconnect.
    func applicationWillTerminate(_ notification: Notification) { state.disable() }

    func popoverDidClose(_ notification: Notification) { popoverClosedAt = Date() }

    @objc private func statusItemClicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else if popover.isShown {
            popover.performClose(nil)
        } else if Date().timeIntervalSince(popoverClosedAt) > 0.3 {
            // The transient popover already closed on mouse-down of this same click; don't reopen it.
            showPopover()
        }
    }

    private func enabledChanged(_ on: Bool) {
        statusItem.button?.image = StatusIcon.image(active: on)
        statusItem.button?.toolTip = on ? "EZControl is on" : "EZControl is off"
    }

    @objc private func showPopover() {
        guard let button = statusItem.button else { return }
        state.refreshAddress()
        NSApp.activate(ignoringOtherApps: true)
        // Size to the current content before showing so it never opens cropped.
        hosting.view.layoutSubtreeIfNeeded()
        popover.contentSize = hosting.view.fittingSize
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    private func showMenu() {
        let menu = NSMenu()
        let toggle = NSMenuItem(title: state.enabled ? "Turn Off" : "Turn On", action: #selector(toggleFromMenu), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        let info = NSMenuItem(title: "Show EZControl", action: #selector(showPopover), keyEquivalent: "")
        info.target = self
        menu.addItem(info)
        let updates = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updates.target = self
        menu.addItem(updates)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit EZControl", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil // keep left-click for the popover
    }

    /// nil follows the system; otherwise force light or dark.
    private func applyAppearance(_ choice: ThemeChoice) {
        popover.appearance = switch choice {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }

    @objc private func checkForUpdates() { state.updater.checkForUpdates() }

    @objc private func toggleFromMenu() { state.setEnabled(!state.enabled) }
}
