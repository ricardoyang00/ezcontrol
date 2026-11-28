import AppKit
import EZControlCore

/// Draws the app icon: a macOS-style rounded square with an indigo→blue gradient and the white mark.
enum IconRenderer {
    static func cgImage(pixels: Int) -> CGImage? {
        let s = CGFloat(pixels)
        guard let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // Flip to y-down so the glyph's coordinates apply directly.
        ctx.translateBy(x: 0, y: s); ctx.scaleBy(x: 1, y: -1)

        // Apple's icon grid: 824/1024 body, ~185/1024 corner radius.
        let inset = s * 100 / 1024
        let body = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
        let shape = CGPath(roundedRect: body, cornerWidth: s * 185 / 1024, cornerHeight: s * 185 / 1024, transform: nil)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: s * 10 / 1024), blur: s * 24 / 1024,
                      color: CGColor(gray: 0, alpha: 0.35))
        ctx.addPath(shape); ctx.setFillColor(CGColor(gray: 0, alpha: 1)); ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(shape); ctx.clip()
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
            CGColor(srgbRed: 0.49, green: 0.38, blue: 1.0, alpha: 1),   // #7D61FF
            CGColor(srgbRed: 0.18, green: 0.61, blue: 1.0, alpha: 1),   // #2E9BFF
        ] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: body.minX, y: body.minY),
                               end: CGPoint(x: body.maxX, y: body.maxY), options: [])
        // Soft top highlight for depth.
        let shine = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
            CGColor(gray: 1, alpha: 0.22), CGColor(gray: 1, alpha: 0),
        ] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(shine, start: CGPoint(x: 0, y: body.minY), end: CGPoint(x: 0, y: body.midY), options: [])

        // The mark, centered on its visual bounds.
        let glyph = CGMutablePath()
        glyph.addPath(LogoGlyph.arrow)
        let waves = LogoGlyph.waves(lineWidth: 1.9)
        let bounds = glyph.boundingBoxOfPath.union(waves.boundingBoxOfPath)
        let scale = body.width * 0.60 / max(bounds.width, bounds.height)
        ctx.translateBy(x: body.midX - bounds.midX * scale, y: body.midY - bounds.midY * scale)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setShadow(offset: CGSize(width: 0, height: 0.25), blur: 0.8, color: CGColor(gray: 0, alpha: 0.25))
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.addPath(glyph); ctx.fillPath()
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.85))
        ctx.addPath(waves); ctx.fillPath()
        ctx.restoreGState()
        return ctx.makeImage()
    }

    /// Writes an .iconset folder that `iconutil -c icns` turns into AppIcon.icns.
    static func writeIconset(to dir: URL) throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for base in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
                guard let img = cgImage(pixels: base * scale) else { continue }
                let data = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
                try data?.write(to: dir.appendingPathComponent(name))
            }
        }
    }
}
