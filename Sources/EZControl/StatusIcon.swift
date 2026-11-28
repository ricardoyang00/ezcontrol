import AppKit
import EZControlCore

enum StatusIcon {
    /// 18 pt menu bar glyph. Inactive: template (adapts to light/dark menu bar). Active: brand blue (royal on light menu bars, periwinkle on dark).
    static func image(active: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.scaleBy(x: rect.width / 24, y: rect.height / 24)
            (active ? Theme.menuBarActive : NSColor.black).setFill()
            ctx.addPath(LogoGlyph.arrow)
            ctx.addPath(LogoGlyph.waves(lineWidth: 2.2))
            ctx.fillPath()
            return true
        }
        image.isTemplate = !active
        image.accessibilityDescription = active ? "EZControl (on)" : "EZControl (off)"
        return image
    }
}
