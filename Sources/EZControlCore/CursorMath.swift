import CoreGraphics

/// Nearest point to `p` that lies on one of `rects` (display bounds, global coordinates).
public func clampPoint(_ p: CGPoint, to rects: [CGRect]) -> CGPoint {
    var best = p
    var bestDistance = CGFloat.infinity
    for r in rects where !r.isEmpty {
        let c = CGPoint(x: min(max(p.x, r.minX), r.maxX - 1),
                        y: min(max(p.y, r.minY), r.maxY - 1))
        let d = (c.x - p.x) * (c.x - p.x) + (c.y - p.y) * (c.y - p.y)
        if d < bestDistance { best = c; bestDistance = d }
    }
    return best
}

/// Pointer acceleration: slow finger movements stay precise, fast ones cover distance.
public func accelerate(_ d: Double, sensitivity: Double) -> Double {
    d * sensitivity * (1 + min(abs(d), 40) / 20)
}
