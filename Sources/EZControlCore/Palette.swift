import CoreGraphics

/// Brand colors. The phone page, popover, menu bar glyph and app icon all draw from these.
public struct BrandColor: Sendable {
    public let hex: String
    public let red, green, blue: Double

    init(_ rgb: UInt32) {
        hex = "#" + String(format: "%06x", rgb)
        red = Double((rgb >> 16) & 0xFF) / 255
        green = Double((rgb >> 8) & 0xFF) / 255
        blue = Double(rgb & 0xFF) / 255
    }

    public func cgColor(alpha: Double = 1) -> CGColor {
        CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }
}

public enum Palette {
    public static let white = BrandColor(0xFFFFFF)
    public static let periwinkle = BrandColor(0x7E89E6)
    public static let royal = BrandColor(0x2537D5)
    public static let black = BrandColor(0x000000)
}
