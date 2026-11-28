import Foundation
import ApplicationServices
import CoreGraphics
import EZControlCore

/// Turns ControlMessages into real mouse/keyboard events via CGEvent.
final class MouseController: InputSink, @unchecked Sendable {
    private let source = CGEventSource(stateID: .hidSystemState)
    private let lock = NSLock()
    private var buttons = ButtonState()
    private var _reverseScroll = false

    var reverseScroll: Bool {
        get { lock.withLock { _reverseScroll } }
        set { lock.withLock { _reverseScroll = newValue } }
    }

    static func ensureAccessibility(prompt: Bool) -> Bool {
        let key = "AXTrustedCheckOptionPrompt" // kAXTrustedCheckOptionPrompt (a non-Sendable global)
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    func handle(_ message: ControlMessage) {
        lock.lock(); defer { lock.unlock() }
        switch message {
        case .auth, .laser, .laserMove: break // laser is handled by LaserOverlay
        case .move(let dx, let dy): _ = move(dx: dx, dy: dy)
        case .click(let b, let n): click(b, count: n)
        case .button(let b, let down): press(b, down: down)
        case .scroll(let dx, let dy): scroll(dx: dx, dy: dy)
        case .key(let k): key(k)
        }
    }

    private var location: CGPoint { CGEvent(source: nil)?.location ?? .zero }

    /// Current pointer position (global, y-down).
    var cursorLocation: CGPoint { lock.withLock { location } }

    /// Moves the pointer like the trackpad does and returns where it ended up.
    func moveCursor(dx: Double, dy: Double) -> CGPoint {
        lock.withLock { move(dx: dx, dy: dy) }
    }

    static func displayBounds() -> [CGRect] {
        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &ids, &count)
        return ids.map(CGDisplayBounds)
    }

    @discardableResult
    private func move(dx: Double, dy: Double) -> CGPoint {
        let ax = accelerate(dx, sensitivity: 1), ay = accelerate(dy, sensitivity: 1)
        let current = location
        let target = clampPoint(CGPoint(x: current.x + ax, y: current.y + ay), to: Self.displayBounds())
        let type: CGEventType = switch buttons.dragButton {
        case .left: .leftMouseDragged
        case .right: .rightMouseDragged
        case nil: .mouseMoved
        }
        let button: CGMouseButton = buttons.dragButton == .right ? .right : .left
        guard let e = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: target, mouseButton: button) else { return current }
        e.setIntegerValueField(.mouseEventDeltaX, value: Int64(ax.rounded()))
        e.setIntegerValueField(.mouseEventDeltaY, value: Int64(ay.rounded()))
        e.post(tap: .cghidEventTap)
        return target
    }

    private func mouseEvent(_ b: MouseButton, down: Bool, clickState: Int64 = 1) {
        let type: CGEventType = switch (b, down) {
        case (.left, true): .leftMouseDown
        case (.left, false): .leftMouseUp
        case (.right, true): .rightMouseDown
        case (.right, false): .rightMouseUp
        }
        guard let e = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: location,
                              mouseButton: b == .left ? .left : .right) else { return }
        e.setIntegerValueField(.mouseEventClickState, value: clickState)
        e.post(tap: .cghidEventTap)
    }

    /// One physical click; `count` is the click state (2 = second click of a double-click),
    /// exactly like a real mouse reports it. The phone tracks tap timing.
    private func click(_ b: MouseButton, count: Int) {
        mouseEvent(b, down: true, clickState: Int64(count))
        mouseEvent(b, down: false, clickState: Int64(count))
        buttons.clicked(b)
    }

    private func press(_ b: MouseButton, down: Bool) {
        guard buttons.press(b, down: down) else { return }
        mouseEvent(b, down: down)
    }

    private func scroll(dx: Double, dy: Double) {
        let sign: Double = _reverseScroll ? -1 : 1
        let (dx, dy) = (dx * sign, dy * sign)
        CGEvent(scrollWheelEvent2Source: source, units: .pixel, wheelCount: 2,
                wheel1: Int32(dy.rounded()), wheel2: Int32(dx.rounded()), wheel3: 0)?
            .post(tap: .cghidEventTap)
    }

    private func key(_ k: SlideKey) {
        let code: CGKeyCode = switch k {
        case .next: 124   // right arrow
        case .prev: 123   // left arrow
        case .escape: 53  // esc
        }
        for down in [true, false] {
            CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down)?.post(tap: .cghidEventTap)
        }
    }
}
