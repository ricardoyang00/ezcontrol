import AppKit
import EZControlCore

/// A glowing red dot drawn above everything (including full-screen presentations),
/// click-through, moved by the phone's laser pad.
@MainActor
final class LaserOverlay {
    private static let size: CGFloat = 44
    private var laser = LaserPointer(displays: MouseController.displayBounds())
    private lazy var window: NSWindow = makeWindow()

    func handle(_ message: ControlMessage) {
        switch message {
        case .laser(let on):
            laser.setVisible(on)
            on ? show() : hide()
        case .laserMove(let dx, let dy):
            laser.move(dx: dx, dy: dy, within: MouseController.displayBounds())
            place()
        default:
            break
        }
    }

    private func show() {
        place()
        window.alphaValue = 0
        window.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { $0.duration = 0.12; window.animator().alphaValue = 1 }
    }

    private func hide() {
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.35; window.animator().alphaValue = 0 }) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.laser.visible else { return }
                self.window.orderOut(nil)
            }
        }
    }

    /// Converts the laser's global y-down point to AppKit's y-up screen coordinates.
    private func place() {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let p = laser.position
        let half = Self.size / 2
        window.setFrameOrigin(NSPoint(x: p.x - half, y: primaryHeight - p.y - half))
    }

    private func makeWindow() -> NSWindow {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Self.size, height: Self.size),
                         styleMask: .borderless, backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = true
        w.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel())) // above full-screen slideshows
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        w.contentView = LaserDotView()
        return w
    }
}

private final class LaserDotView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
            CGColor(srgbRed: 1, green: 0.15, blue: 0.1, alpha: 0.55),
            CGColor(srgbRed: 1, green: 0.1, blue: 0.1, alpha: 0),
        ] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(glow, startCenter: c, startRadius: 0, endCenter: c, endRadius: bounds.width / 2, options: [])
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0.2, blue: 0.15, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14))
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0.85, blue: 0.8, alpha: 0.9))
        ctx.fillEllipse(in: CGRect(x: c.x - 3, y: c.y - 3, width: 6, height: 6))
    }
}

/// Sends laser messages to the overlay (on the main thread) and everything else to the mouse.
final class InputRouter: InputSink, @unchecked Sendable {
    private let mouse: MouseController
    private let laser: LaserOverlay

    init(mouse: MouseController, laser: LaserOverlay) {
        self.mouse = mouse
        self.laser = laser
    }

    func handle(_ message: ControlMessage) {
        switch message {
        case .laser, .laserMove:
            DispatchQueue.main.async { [laser] in MainActor.assumeIsolated { laser.handle(message) } }
        default:
            mouse.handle(message)
        }
    }
}
