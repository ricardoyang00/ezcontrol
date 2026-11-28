import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let state = AppState()
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private lazy var hosting = NSHostingController(rootView: PairingView(state: state))

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = StatusIcon.image(active: false)
            button.target = self
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = "EZControl — click to turn on"
        }
        popover.behavior = .transient
        hosting.sizingOptions = .preferredContentSize // popover follows content (e.g. warning appearing)
        popover.contentViewController = hosting
        state.onEnabledChanged = { [weak self] on in self?.enabledChanged(on) }
    }

    func applicationWillTerminate(_ notification: Notification) { state.disable() }

    @objc private func statusItemClicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            state.toggle()
            if state.error != nil { showPopover() } // e.g. port busy: explain why it didn't turn on
        }
    }

    private func enabledChanged(_ on: Bool) {
        statusItem.button?.image = StatusIcon.image(active: on)
        statusItem.button?.toolTip = on ? "EZControl is on — click to turn off" : "EZControl — click to turn on"
        // Next run-loop tick: lets SwiftUI apply the new state before we measure it.
        if on { DispatchQueue.main.async { self.showPopover() } } else { popover.performClose(nil) }
    }

    @objc private func showPopover() {
        guard let button = statusItem.button else { return }
        state.refreshAddress()
        NSApp.activate(ignoringOtherApps: true)
        // Size to the *current* content before showing; otherwise the popover opens at the
        // previous (smaller) size and grows upward off the screen once SwiftUI catches up.
        hosting.view.layoutSubtreeIfNeeded()
        popover.contentSize = hosting.view.fittingSize
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    private func showMenu() {
        let menu = NSMenu()
        let toggle = NSMenuItem(title: state.enabled ? "Turn Off" : "Turn On", action: #selector(toggleFromMenu), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        let info = NSMenuItem(title: "Show Pairing Info", action: #selector(showPopover), keyEquivalent: "")
        info.target = self
        menu.addItem(info)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit EZControl", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil // keep left-click as the toggle
    }

    @objc private func toggleFromMenu() { state.toggle() }
}
