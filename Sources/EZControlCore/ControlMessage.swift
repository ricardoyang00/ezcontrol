import Foundation

public enum MouseButton: String, Sendable { case left, right }
public enum SlideKey: String, Sendable { case next, prev, escape }

/// Where a continuous gesture is: fingers down and moving, then lifted.
public enum GesturePhase: String, Sendable { case begin, change, end }

/// One message from the phone. Wire format is a small JSON object keyed by "t".
public enum ControlMessage: Equatable, Sendable {
    case auth(code: String)
    case move(dx: Double, dy: Double)
    case click(button: MouseButton, count: Int)
    case button(button: MouseButton, down: Bool)
    /// Wheel-style scroll (`phase` nil) or a two-finger trackpad scroll. On `.end`, dx/dy is the
    /// release velocity in points per frame (1/60 s), used for momentum.
    case scroll(dx: Double, dy: Double, phase: GesturePhase? = nil)
    /// A finger touched the pad (stops momentum scrolling, like a real trackpad).
    case touch
    /// Pinch: `magnification` is the change since the last event (0.1 = 10% bigger).
    case zoom(magnification: Double, phase: GesturePhase)
    /// Two-finger rotation in degrees since the last event, counterclockwise positive.
    case rotate(degrees: Double, phase: GesturePhase)
    /// Two-finger double tap.
    case smartZoom
    /// Three-finger tap.
    case lookUp
    /// A three/four-finger swipe or a thumb-and-fingers pinch.
    case swipe(Swipe)
    case key(SlideKey)
    case laser(on: Bool)
    case laserMove(dx: Double, dy: Double)

    static let maxDelta = 2000.0
    static let maxLength = 1024

    public static func parse(_ text: String) -> ControlMessage? {
        guard text.utf8.count <= maxLength,
              let obj = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any],
              let t = obj["t"] as? String else { return nil }

        func num(_ k: String) -> Double? {
            guard let v = (obj[k] as? NSNumber)?.doubleValue, v.isFinite else { return nil }
            return min(max(v, -maxDelta), maxDelta)
        }
        func button() -> MouseButton? { (obj["b"] as? String).flatMap(MouseButton.init) }
        func phase() -> GesturePhase? { (obj["p"] as? String).flatMap(GesturePhase.init) }

        switch t {
        case "auth":
            return (obj["code"] as? String).map { .auth(code: $0) }
        case "move":
            guard let dx = num("dx"), let dy = num("dy") else { return nil }
            return .move(dx: dx, dy: dy)
        case "scroll":
            guard let dx = num("dx"), let dy = num("dy") else { return nil }
            if obj["p"] == nil { return .scroll(dx: dx, dy: dy) }
            guard let p = phase() else { return nil }
            return .scroll(dx: dx, dy: dy, phase: p)
        case "touch":
            return .touch
        case "zoom":
            guard let m = num("m"), let p = phase() else { return nil }
            return .zoom(magnification: min(max(m, -0.9), 2), phase: p)
        case "rotate":
            guard let r = num("r"), let p = phase() else { return nil }
            return .rotate(degrees: min(max(r, -180), 180), phase: p)
        case "smartzoom":
            return .smartZoom
        case "lookup":
            return .lookUp
        case "swipe":
            guard let d = (obj["d"] as? String).flatMap(SwipeDirection.init),
                  let f = num("f"), (3...5).contains(f) else { return nil }
            return .swipe(Swipe(fingers: min(Int(f), 4), direction: d))
        case "click":
            guard let b = button() else { return nil }
            let n = Int(num("n") ?? 1)
            return .click(button: b, count: min(max(n, 1), 3))
        case "btn":
            guard let b = button(), let down = obj["down"] as? Bool else { return nil }
            return .button(button: b, down: down)
        case "laser":
            if let on = obj["on"] as? Bool { return .laser(on: on) }
            guard let dx = num("dx"), let dy = num("dy") else { return nil }
            return .laserMove(dx: dx, dy: dy)
        case "key":
            return (obj["k"] as? String).flatMap(SlideKey.init).map { .key($0) }
        default:
            return nil
        }
    }
}
