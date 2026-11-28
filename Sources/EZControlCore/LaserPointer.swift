import CoreGraphics

/// Position and visibility of the on-screen laser dot, in global display coordinates (y-down).
/// Independent of the real mouse pointer, and remembered between uses.
public struct LaserPointer: Sendable {
    public private(set) var position: CGPoint
    public private(set) var visible = false

    /// Starts at the center of the first (main) display.
    public init(displays: [CGRect]) {
        let main = displays.first ?? .zero
        position = CGPoint(x: main.midX, y: main.midY)
    }

    public mutating func setVisible(_ on: Bool) { visible = on }

    public mutating func move(dx: Double, dy: Double, within displays: [CGRect]) {
        position = clampPoint(CGPoint(x: position.x + dx, y: position.y + dy), to: displays)
    }
}
