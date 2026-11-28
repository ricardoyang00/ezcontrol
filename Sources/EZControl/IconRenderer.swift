import AppKit
import EZControlCore

/// Draws the app icon: a light liquid-glass tile with soft neon light and the mark in brand blues.
enum IconRenderer {
    static func cgImage(pixels: Int) -> CGImage? {
        let s = CGFloat(pixels)
        let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // Flip to y-down so the glyph's coordinates apply directly.
        ctx.translateBy(x: 0, y: s); ctx.scaleBy(x: 1, y: -1)
        func gradient(_ colors: [CGColor]) -> CGGradient {
            CGGradient(colorsSpace: rgb, colors: colors as CFArray, locations: nil)!
        }

        // Apple's icon grid: 824/1024 body, ~185/1024 corner radius.
        let inset = s * 100 / 1024
        let body = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
        let shape = CGPath(roundedRect: body, cornerWidth: s * 185 / 1024, cornerHeight: s * 185 / 1024, transform: nil)

        // Neutral drop shadow, like system icons.
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: s * 10 / 1024), blur: s * 24 / 1024, color: CGColor(gray: 0, alpha: 0.28))
        ctx.addPath(shape); ctx.setFillColor(Palette.white.cgColor()); ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(shape); ctx.clip()
        // Light base.
        ctx.drawLinearGradient(gradient([Palette.white.cgColor(), CGColor(srgbRed: 0.91, green: 0.92, blue: 1, alpha: 1)]),
                               start: CGPoint(x: 0, y: body.minY), end: CGPoint(x: 0, y: body.maxY), options: [])
        // Soft neon light blobs behind the glass.
        func blob(_ c: BrandColor, alpha: CGFloat, at p: CGPoint, radius: CGFloat) {
            ctx.drawRadialGradient(gradient([c.cgColor(alpha: alpha), c.cgColor(alpha: 0)]),
                                   startCenter: p, startRadius: 0, endCenter: p, endRadius: radius, options: [])
        }
        blob(Palette.periwinkle, alpha: 0.65, at: CGPoint(x: body.minX + body.width * 0.18, y: body.minY + body.height * 0.15), radius: body.width * 0.70)
        blob(Palette.royal, alpha: 0.38, at: CGPoint(x: body.minX + body.width * 0.92, y: body.minY + body.height * 0.95), radius: body.width * 0.62)
        // Frosted veil keeps it light.
        ctx.setFillColor(Palette.white.cgColor(alpha: 0.28)); ctx.fill(body)
        // Glass specular sheen across the top.
        ctx.drawLinearGradient(gradient([Palette.white.cgColor(alpha: 0.65), Palette.white.cgColor(alpha: 0)]),
                               start: CGPoint(x: 0, y: body.minY), end: CGPoint(x: 0, y: body.minY + body.height * 0.48), options: [])

        // The mark, centered on its visual bounds.
        let arrow = LogoGlyph.arrow
        let waves = LogoGlyph.waves(lineWidth: 1.9)
        let bounds = arrow.boundingBoxOfPath.union(waves.boundingBoxOfPath)
        let scale = body.width * 0.58 / max(bounds.width, bounds.height)
        ctx.saveGState()
        ctx.translateBy(x: body.midX - bounds.midX * scale, y: body.midY - bounds.midY * scale)
        ctx.scaleBy(x: scale, y: scale)
        // Neon glow under the mark.
        ctx.saveGState()
        // Shadow blur is in pixels, independent of the CTM.
        ctx.setShadow(offset: .zero, blur: s * 40 / 1024, color: Palette.periwinkle.cgColor(alpha: 0.9))
        ctx.setFillColor(Palette.royal.cgColor())
        ctx.addPath(arrow); ctx.addPath(waves); ctx.fillPath()
        ctx.restoreGState()
        // Waves in periwinkle → royal, arrow in royal with a lighter top.
        ctx.saveGState()
        ctx.addPath(waves); ctx.clip()
        ctx.drawLinearGradient(gradient([Palette.periwinkle.cgColor(), Palette.royal.cgColor()]),
                               start: CGPoint(x: bounds.maxX, y: bounds.minY), end: CGPoint(x: bounds.minX, y: bounds.maxY), options: [])
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(arrow); ctx.clip()
        ctx.setFillColor(Palette.royal.cgColor()); ctx.fill(arrow.boundingBoxOfPath)
        // Glassy highlight on the upper half of the arrow.
        ctx.drawLinearGradient(gradient([Palette.white.cgColor(alpha: 0.35), Palette.white.cgColor(alpha: 0)]),
                               start: CGPoint(x: 0, y: arrow.boundingBoxOfPath.minY),
                               end: CGPoint(x: 0, y: arrow.boundingBoxOfPath.midY), options: [])
        ctx.restoreGState()
        ctx.restoreGState()

        // Glass rim: bright edge on top, faint blue edge at the bottom.
        ctx.addPath(shape)
        ctx.setLineWidth(s * 10 / 1024)
        ctx.replacePathWithStrokedPath()
        ctx.clip()
        ctx.drawLinearGradient(gradient([Palette.white.cgColor(alpha: 0.95), Palette.periwinkle.cgColor(alpha: 0.35)]),
                               start: CGPoint(x: 0, y: body.minY), end: CGPoint(x: 0, y: body.maxY), options: [])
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
