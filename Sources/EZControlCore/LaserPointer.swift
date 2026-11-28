import CoreGraphics

/// Position and visibility of the on-screen laser dot, in global display coordinates (y-down).
/// The laser drives the real cursor; the dot appears at the cursor and follows it.
public struct LaserPointer: Sendable {
    public private(set) var position: CGPoint = .zero
    public private(set) var visible = false

    public init() {}

    public mutating func show(at cursor: CGPoint, within displays: [CGRect]) {
        position = clampPoint(cursor, to: displays)
        visible = true
    }

    public mutating func follow(_ cursor: CGPoint, within displays: [CGRect]) {
        position = clampPoint(cursor, to: displays)
    }

    public mutating func hide() { visible = false }
}
