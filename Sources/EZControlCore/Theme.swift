/// A user's theme preference. `system` follows the device's light/dark appearance.
public enum ThemeChoice: String, CaseIterable, Sendable {
    case system, light, dark

    public func resolved(systemIsDark: Bool) -> ResolvedTheme {
        switch self {
        case .system: systemIsDark ? .dark : .light
        case .light: .light
        case .dark: .dark
        }
    }
}

public enum ResolvedTheme: String, Sendable { case light, dark }

/// Tells phones which UI theme, logo style and laser color to use. "system" lets the phone follow
/// its own appearance.
public func themeMessage(ui: ThemeChoice, logo: ThemeChoice, laser: LaserColor = .default) -> String {
    #"{"t":"theme","ui":"\#(ui.rawValue)","logo":"\#(logo.rawValue)","laser":"\#(laser.hex)"}"#
}
