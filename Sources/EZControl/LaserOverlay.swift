import AppKit
import EZControlCore

/// A glowing laser dot (red by default) drawn above everything (including full-screen presentations),
/// click-through. It rides on the real cursor, which the phone's laser pad moves.
@MainActor
final class LaserOverlay {
    private static let size: CGFloat = 48
    private var laser = LaserPointer()
    private lazy var window: NSWindow = makeWindow()
    private let dot = LaserDotView()

    var color: LaserColor {
        get { dot.color }
        set { dot.color = newValue }
    }

    func show(at cursor: CGPoint) {
        laser.show(at: cursor, within: MouseController.displayBounds())
        place()
        window.alphaValue = 0
        window.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { $0.duration = 0.12; window.animator().alphaValue = 1 }
    }

    func follow(_ cursor: CGPoint) {
        guard laser.visible else { return }
        laser.follow(cursor, within: MouseController.displayBounds())
        place()
    }

    func hide() {
        guard laser.visible else { return }
        laser.hide()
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
        w.contentView = dot
        return w
    }
}

/// Laser dot: white-hot core, colored center, soft glow in the same color.
private final class LaserDotView: NSView {
    var color = LaserColor.default { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
            color.cgColor(alpha: 0.6),
            color.cgColor(alpha: 0),
        ] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(glow, startCenter: c, startRadius: 4, endCenter: c, endRadius: bounds.width / 2, options: [])
        ctx.setFillColor(color.cgColor())
        ctx.fillEllipse(in: CGRect(x: c.x - 8, y: c.y - 8, width: 16, height: 16))
        ctx.setFillColor(color.lightened(0.8).cgColor(alpha: 0.95))
        ctx.fillEllipse(in: CGRect(x: c.x - 3.5, y: c.y - 3.5, width: 7, height: 7))
    }
}

/// Laser messages move the real cursor and the dot with it (dot on the main thread);
/// everything else goes straight to the mouse.
final class InputRouter: InputSink, @unchecked Sendable {
    private let mouse: MouseController
    private let laser: LaserOverlay

    init(mouse: MouseController, laser: LaserOverlay) {
        self.mouse = mouse
        self.laser = laser
    }

    func handle(_ message: ControlMessage) {
        switch message {
        case .laser(let on):
            let cursor = mouse.cursorLocation
            onMain { on ? $0.show(at: cursor) : $0.hide() }
        case .laserMove(let dx, let dy):
            let cursor = mouse.moveCursor(dx: dx, dy: dy)
            onMain { $0.follow(cursor) }
        default:
            mouse.handle(message)
        }
    }

    private func onMain(_ work: @escaping @MainActor (LaserOverlay) -> Void) {
        DispatchQueue.main.async { [laser] in MainActor.assumeIsolated { work(laser) } }
    }
}
