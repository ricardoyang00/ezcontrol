import Foundation

public enum MouseButton: String, Sendable { case left, right }
public enum SlideKey: String, Sendable { case next, prev, escape }

/// One message from the phone. Wire format is a small JSON object keyed by "t".
public enum ControlMessage: Equatable, Sendable {
    case auth(code: String)
    case move(dx: Double, dy: Double)
    case click(button: MouseButton, count: Int)
    case button(button: MouseButton, down: Bool)
    case scroll(dx: Double, dy: Double)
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

        switch t {
        case "auth":
            return (obj["code"] as? String).map { .auth(code: $0) }
        case "move":
            guard let dx = num("dx"), let dy = num("dy") else { return nil }
            return .move(dx: dx, dy: dy)
        case "scroll":
            guard let dx = num("dx"), let dy = num("dy") else { return nil }
            return .scroll(dx: dx, dy: dy)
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
