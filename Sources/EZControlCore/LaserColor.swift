import CoreGraphics

/// The laser dot's color, as an sRGB "#rrggbb" string. Classic red by default.
public struct LaserColor: Equatable, Sendable {
    public let hex: String
    public let red, green, blue: Double

    public static let red = LaserColor(hex: "#ff3b30")!
    public static let `default` = red

    /// Ready-made choices shown in Settings.
    public static let presets: [(name: String, color: LaserColor)] = [
        ("Red", red),
        ("Green", LaserColor(hex: "#30d158")!),
        ("Blue", LaserColor(hex: "#0a84ff")!),
        ("Purple", LaserColor(hex: "#bf5af2")!),
        ("Orange", LaserColor(hex: "#ff9f0a")!),
        ("Pink", LaserColor(hex: "#ff2d92")!),
    ]

    /// Accepts "#rrggbb" or "rrggbb" (any case); anything else is nil.
    public init?(hex: String) {
        let digits = hex.hasPrefix("#") ? hex.dropFirst() : Substring(hex)
        guard digits.count == 6, digits.allSatisfy(\.isHexDigit), let rgb = UInt32(digits, radix: 16) else { return nil }
        self.init(rgb: rgb)
    }

    public init(red: Double, green: Double, blue: Double) {
        func byte(_ v: Double) -> UInt32 { UInt32((min(max(v, 0), 1) * 255).rounded()) }
        self.init(rgb: byte(red) << 16 | byte(green) << 8 | byte(blue))
    }

    private init(rgb: UInt32) {
        hex = "#" + String(format: "%06x", rgb)
        red = Double((rgb >> 16) & 0xFF) / 255
        green = Double((rgb >> 8) & 0xFF) / 255
        blue = Double(rgb & 0xFF) / 255
    }

    public func cgColor(alpha: Double = 1) -> CGColor {
        CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }

    /// This color mixed toward white by `amount` (0…1), for the dot's hot center.
    public func lightened(_ amount: Double) -> LaserColor {
        LaserColor(red: red + (1 - red) * amount, green: green + (1 - green) * amount, blue: blue + (1 - blue) * amount)
    }
}
