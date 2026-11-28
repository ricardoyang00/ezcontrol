import AppKit
import EZControlCore
import SwiftUI

extension BrandColor {
    var nsColor: NSColor { NSColor(srgbRed: red, green: green, blue: blue, alpha: 1) }
    var color: Color { Color(nsColor) }
}

enum Theme {
    static let periwinkle = Palette.periwinkle.color
    static let royal = Palette.royal.color
    static let gradient = LinearGradient(colors: [periwinkle, royal], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// "On" color for the menu bar glyph: royal on a light menu bar, periwinkle on a dark one.
    static let menuBarActive = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? Palette.periwinkle.nsColor : Palette.royal.nsColor
    }
}

/// Liquid Glass on macOS 26+, frosted material before that.
struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 14
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            content.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(.white.opacity(0.7)))
        }
    }
}

struct GlassButton: ViewModifier {
    var prominent = false
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            if prominent { content.buttonStyle(.glassProminent).tint(Theme.royal) } else { content.buttonStyle(.glass) }
        } else {
            if prominent { content.buttonStyle(.borderedProminent).tint(Theme.royal) } else { content.buttonStyle(.bordered) }
        }
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 14) -> some View { modifier(GlassCard(cornerRadius: cornerRadius)) }
    func glassButton(prominent: Bool = false) -> some View { modifier(GlassButton(prominent: prominent)) }
}

/// Soft neon light behind the popover's glass, light or dark.
struct NeonBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            LinearGradient(colors: dark ? [Color(red: 0.04, green: 0.05, blue: 0.13), .black]
                                        : [.white, Color(red: 0.95, green: 0.96, blue: 1)],
                           startPoint: .top, endPoint: .bottom)
            Circle().fill(Theme.periwinkle.opacity(dark ? 0.32 : 0.45)).frame(width: 260).blur(radius: 70).offset(x: -120, y: -170)
            Circle().fill(Theme.royal.opacity(dark ? 0.55 : 0.22)).frame(width: 240).blur(radius: 80).offset(x: 130, y: 200)
        }
        .ignoresSafeArea()
    }
}

extension Theme {
    /// Brand accent that keeps contrast: royal on light, periwinkle on dark.
    static func accent(_ scheme: ColorScheme) -> Color { scheme == .dark ? periwinkle : royal }
    static func codeGradient(_ scheme: ColorScheme) -> LinearGradient {
        scheme == .dark
            ? LinearGradient(colors: [.white, periwinkle], startPoint: .topLeading, endPoint: .bottomTrailing)
            : gradient
    }
}
