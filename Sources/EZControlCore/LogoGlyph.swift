import CoreGraphics

/// The EZControl mark — a pointer sending two signal waves — in a 24×24, y-down box.
/// Shared by the menu bar glyph and the app icon so both always match.
public enum LogoGlyph {
    static let tip = CGPoint(x: 4, y: 10.5)

    public static var arrow: CGPath {
        let pts: [(CGFloat, CGFloat)] = [(0, 0), (0, 11.8), (3.1, 9.1), (5.3, 13.2), (7.1, 12.4), (4.9, 8.3), (9.1, 8.1)]
        let path = CGMutablePath()
        path.addLines(between: pts.map { CGPoint(x: tip.x + $0.0, y: tip.y + $0.1) })
        path.closeSubpath()
        return path
    }

    /// Two concentric arcs up and to the right of the pointer tip, stroked into a fillable path.
    public static func waves(lineWidth: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for r in [CGFloat(6), 10] {
            let arc = CGMutablePath()
            arc.addArc(center: tip, radius: r, startAngle: -.pi * 0.36, endAngle: .pi * 0.06, clockwise: false)
            path.addPath(arc.copy(strokingWithWidth: lineWidth, lineCap: .round, lineJoin: .round, miterLimit: 1))
        }
        return path
    }
}
