import Foundation

/// User preferences, persisted in UserDefaults.
public final class SettingsStore: @unchecked Sendable {
    public static let defaultPort: UInt16 = 8765
    fileprivate let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// 1024–65535; anything else reads back as the default.
    public var port: UInt16 {
        get {
            let p = defaults.integer(forKey: "port")
            return (1024...65535).contains(p) ? UInt16(p) : Self.defaultPort
        }
        set { defaults.set(Int(newValue), forKey: "port") }
    }

    public var enableAtLaunch: Bool {
        get { defaults.bool(forKey: "enableAtLaunch") }
        set { defaults.set(newValue, forKey: "enableAtLaunch") }
    }

    public var keepSameCode: Bool {
        get { defaults.bool(forKey: "keepSameCode") }
        set { defaults.set(newValue, forKey: "keepSameCode") }
    }

    public var reverseScroll: Bool {
        get { defaults.bool(forKey: "reverseScroll") }
        set { defaults.set(newValue, forKey: "reverseScroll") }
    }

    /// Theme of the popover and phone page.
    public var appearance: ThemeChoice {
        get { defaults.string(forKey: "appearance").flatMap(ThemeChoice.init) ?? .system }
        set { defaults.set(newValue.rawValue, forKey: "appearance") }
    }

    /// Light or dark logo (popover header, phone page).
    public var logoStyle: ThemeChoice {
        get { defaults.string(forKey: "logoStyle").flatMap(ThemeChoice.init) ?? .system }
        set { defaults.set(newValue.rawValue, forKey: "logoStyle") }
    }

    /// Color of the laser dot on the Mac and the phone.
    public var laserColor: LaserColor {
        get { defaults.string(forKey: "laserColor").flatMap(LaserColor.init(hex:)) ?? .default }
        set { defaults.set(newValue.hex, forKey: "laserColor") }
    }

    /// The code for the next session: the saved one when `keepSameCode`, otherwise a fresh one.
    public func pairingCode() -> String {
        guard keepSameCode else { return PairingSession.randomCode() }
        if let saved = defaults.string(forKey: "savedCode"), saved.count == 6 { return saved }
        let code = PairingSession.randomCode()
        defaults.set(code, forKey: "savedCode")
        return code
    }

    public func resetSavedCode() {
        defaults.removeObject(forKey: "savedCode")
    }
}

extension SettingsStore {
    /// Turning "keep" on adopts the code currently in use (if any), so it is the one that stays.
    /// Turning it off forgets the saved code.
    public func setKeepSameCode(_ on: Bool, currentCode: String?) {
        keepSameCode = on
        if on, let code = currentCode, code.count == 6, code.allSatisfy(\.isNumber) {
            defaults.set(code, forKey: "savedCode")
        } else if !on {
            resetSavedCode()
        }
    }
}
