import Foundation
import ApplicationServices
import CoreGraphics
import AppKit
import EZControlCore

/// Turns ControlMessages into real mouse/keyboard events via CGEvent.
final class MouseController: InputSink, @unchecked Sendable {
    private let source = CGEventSource(stateID: .hidSystemState)
    private let lock = NSLock()
    private var buttons = ButtonState()
    private var _reverseScroll = false
    private var _prefs = TrackpadPrefs()
    private var scrollRemainder = CGPoint.zero
    private var momentum: Momentum?
    private let momentumQueue = DispatchQueue(label: "ezcontrol.momentum")
    /// Mission Control was opened by a swipe and nothing has happened since, so a swipe down closes it.
    private var missionControlOpen = false

    var reverseScroll: Bool {
        get { lock.withLock { _reverseScroll } }
        set { lock.withLock { _reverseScroll = newValue } }
    }

    /// The Mac's trackpad settings, which decide what gestures do.
    var prefs: TrackpadPrefs {
        get { lock.withLock { _prefs } }
        set { lock.withLock { _prefs = newValue } }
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
        case .click(let b, let n): missionControlOpen = false; click(b, count: n)
        case .button(let b, let down): missionControlOpen = false; press(b, down: down)
        case .scroll(let dx, let dy, let phase): scroll(dx: dx, dy: dy, phase: phase)
        case .touch: stopMomentum()
        case .zoom(let m, let phase): if _prefs.pinchToZoom { gesture(.magnify, value: m, phase: phase) }
        case .rotate(let r, let phase): if _prefs.rotate { gesture(.rotate, value: r, phase: phase) }
        case .smartZoom: if _prefs.smartZoom { gesture(.smartMagnify, value: 0, phase: .end) }
        case .lookUp: if _prefs.lookUpThreeFingerTap { keystroke(2, flags: [.maskControl, .maskCommand]) } // ⌃⌘D
        case .swipe(let swipe): _prefs.action(for: swipe).map(perform)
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

    // MARK: - Scrolling

    private func scroll(dx: Double, dy: Double, phase: GesturePhase?) {
        // Synthetic events skip the system's natural-scrolling flip, so apply it here.
        let sign: Double = (_reverseScroll ? -1 : 1) * (_prefs.naturalScrolling ? 1 : -1)
        let (dx, dy) = (dx * sign, dy * sign)
        guard let phase else {
            CGEvent(scrollWheelEvent2Source: source, units: .pixel, wheelCount: 2,
                    wheel1: Int32(dy.rounded()), wheel2: Int32(dx.rounded()), wheel3: 0)?
                .post(tap: .cghidEventTap)
            return
        }
        switch phase {
        case .begin:
            stopMomentum()
            scrollRemainder = .zero
            postScroll(dx: dx, dy: dy, phase: 1)
        case .change:
            postScroll(dx: dx, dy: dy, phase: 2)
        case .end:
            postScroll(dx: 0, dy: 0, phase: 4)
            if _prefs.momentumScrolling, hypot(dx, dy) > 1 { startMomentum(vx: dx, vy: dy) }
        }
    }

    /// One continuous (trackpad-style) scroll event. `phase` is a CGScrollPhase, `momentum` a CGMomentumScrollPhase.
    private func postScroll(dx: Double, dy: Double, phase: Int64 = 0, momentum: Int64 = 0) {
        scrollRemainder.x += dx; scrollRemainder.y += dy
        let wx = scrollRemainder.x.rounded(.towardZero), wy = scrollRemainder.y.rounded(.towardZero)
        scrollRemainder.x -= wx; scrollRemainder.y -= wy
        guard let e = CGEvent(scrollWheelEvent2Source: source, units: .pixel, wheelCount: 2,
                              wheel1: Int32(wy), wheel2: Int32(wx), wheel3: 0) else { return }
        e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        e.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
        e.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentum)
        e.post(tap: .cghidEventTap)
    }

    /// Momentum keeps the content gliding after the fingers lift, slowing down like macOS does.
    private final class Momentum: @unchecked Sendable {
        var vx: Double, vy: Double
        var started = false
        let timer: DispatchSourceTimer
        init(vx: Double, vy: Double, timer: DispatchSourceTimer) { self.vx = vx; self.vy = vy; self.timer = timer }
    }

    private func startMomentum(vx: Double, vy: Double) {
        let timer = DispatchSource.makeTimerSource(queue: momentumQueue)
        let m = Momentum(vx: vx, vy: vy, timer: timer)
        momentum = m
        timer.schedule(deadline: .now(), repeating: .milliseconds(16), leeway: .milliseconds(2))
        timer.setEventHandler { [weak self, weak m] in
            guard let self, let m else { return }
            self.lock.withLock {
                guard self.momentum === m else { return }
                m.vx *= Self.momentumDecay; m.vy *= Self.momentumDecay
                if hypot(m.vx, m.vy) < 0.4 { self.stopMomentum(); return }
                self.postScroll(dx: m.vx, dy: m.vy, momentum: m.started ? 2 : 1)
                m.started = true
            }
        }
        timer.resume()
    }

    /// Per-frame (60 Hz) speed retention, close to the system's normal deceleration rate.
    private static let momentumDecay = 0.965

    /// Ends any momentum scroll; call with `lock` held.
    private func stopMomentum() {
        guard let m = momentum else { return }
        momentum = nil
        m.timer.cancel()
        if m.started { postScroll(dx: 0, dy: 0, momentum: 3) }
    }

    // MARK: - Gestures

    /// Gesture subtypes of the private CGSEventGesture (type 29) that AppKit turns into NSEvents.
    private enum GestureKind: Int64 {
        case rotate = 5, magnify = 8, swipe = 16, smartMagnify = 22
        case beginGesture = 61, endGesture = 62
    }

    /// Posts a pinch / rotate / smart-zoom / swipe event like a real trackpad does: wrapped in
    /// begin/end-gesture events, which WindowServer needs before it delivers swipes.
    private func gesture(_ kind: GestureKind, value: Double, phase: GesturePhase, swipeDirection: Int64 = 0) {
        let oneShot = kind == .swipe || kind == .smartMagnify
        if phase == .begin || oneShot { postGesture(.beginGesture, next: kind) }
        postGesture(kind, value: value, phase: phase, swipeDirection: swipeDirection)
        if phase == .end || oneShot { postGesture(.endGesture, next: kind) }
    }

    private func postGesture(_ kind: GestureKind, value: Double = 0, phase: GesturePhase = .end,
                             swipeDirection: Int64 = 0, next: GestureKind? = nil) {
        guard let e = CGEvent(source: source), let type = CGEventType(rawValue: 29) else { return }
        e.type = type
        e.location = location
        e.setIntegerValueField(Self.gestureSubtype, value: kind.rawValue)
        let cgPhase: Int64 = switch phase { case .begin: 1; case .change: 2; case .end: 4 }
        switch kind {
        case .magnify:
            e.setIntegerValueField(Self.gesturePhase, value: cgPhase)
            e.setDoubleValueField(Self.gestureMagnification, value: phase == .end ? 0 : value)
        case .rotate:
            e.setIntegerValueField(Self.gesturePhase, value: cgPhase)
            e.setDoubleValueField(Self.gestureRotation, value: phase == .end ? 0 : value)
        case .swipe, .smartMagnify:
            e.setIntegerValueField(Self.gesturePhase, value: cgPhase)
            e.setIntegerValueField(Self.gestureSwipeDirection, value: swipeDirection)
        case .beginGesture, .endGesture:
            e.setIntegerValueField(Self.gestureNextSubtype, value: next?.rawValue ?? 0)
        }
        e.post(tap: .cghidEventTap)
    }

    private static let gestureNextSubtype = CGEventField(rawValue: 53)!
    private static let gestureSubtype = CGEventField(rawValue: 110)!
    private static let gestureMagnification = CGEventField(rawValue: 113)!
    private static let gestureRotation = CGEventField(rawValue: 114)!
    private static let gestureSwipeDirection = CGEventField(rawValue: 115)!
    private static let gesturePhase = CGEventField(rawValue: 132)!

    private func perform(_ action: GestureAction) {
        let opensMissionControl = action == .missionControl
        defer { missionControlOpen = opensMissionControl }
        switch action {
        // Navigation swipes: direction 4 is "swipe left" (back), 8 "swipe right" (forward).
        case .back: gesture(.swipe, value: 0, phase: .end, swipeDirection: 4)
        case .forward: gesture(.swipe, value: 0, phase: .end, swipeDirection: 8)
        case .previousSpace: keystroke(123, flags: [.maskControl, .maskSecondaryFn]) // ⌃←
        case .nextSpace: keystroke(124, flags: [.maskControl, .maskSecondaryFn])     // ⌃→
        case .missionControl: if !missionControlOpen { SystemActions.dock("com.apple.expose.awake") }
        case .exitMissionControl: if missionControlOpen { SystemActions.dock("com.apple.expose.awake") }
        case .appExpose: SystemActions.dock("com.apple.expose.front.awake")
        case .showDesktop: SystemActions.dock("com.apple.showdesktop.awake")
        case .launchpad: SystemActions.launchpad()
        }
    }

    private func keystroke(_ code: CGKeyCode, flags: CGEventFlags) {
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down) else { continue }
            e.flags = flags
            e.post(tap: .cghidEventTap)
        }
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

/// System features a real trackpad's gestures open.
enum SystemActions {
    private typealias SendNotification = @convention(c) (CFString, Int32) -> Void
    // CoreDockSendNotification is private but has been stable for many macOS releases; it's how
    // Mission Control, App Exposé and Show Desktop are reached without key shortcuts.
    private static let sendNotification: SendNotification? = {
        guard let lib = dlopen("/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices", RTLD_LAZY),
              let sym = dlsym(lib, "CoreDockSendNotification") else { return nil }
        return unsafeBitCast(sym, to: SendNotification.self)
    }()

    static func dock(_ notification: String) {
        sendNotification?(notification as CFString, 0)
    }

    /// macOS 26 replaced Launchpad with the Apps app.
    static func launchpad() {
        let apps = URL(fileURLWithPath: "/System/Applications/Apps.app")
        if FileManager.default.fileExists(atPath: apps.path) {
            DispatchQueue.main.async { NSWorkspace.shared.openApplication(at: apps, configuration: .init()) }
        } else {
            dock("com.apple.launchpad.toggle")
        }
    }
}
