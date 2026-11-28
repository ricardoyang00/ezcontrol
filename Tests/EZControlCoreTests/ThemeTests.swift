import Testing
@testable import EZControlCore

@Test func systemChoiceFollowsSystem() {
    #expect(ThemeChoice.system.resolved(systemIsDark: true) == .dark)
    #expect(ThemeChoice.system.resolved(systemIsDark: false) == .light)
}

@Test func explicitChoiceIgnoresSystem() {
    #expect(ThemeChoice.light.resolved(systemIsDark: true) == .light)
    #expect(ThemeChoice.dark.resolved(systemIsDark: false) == .dark)
}

@Test func themeSettingsDefaultToSystemAndPersist() {
    let d = freshDefaults()
    let s = SettingsStore(defaults: d)
    #expect(s.appearance == .system)
    #expect(s.logoStyle == .system)
    s.appearance = .dark
    s.logoStyle = .light
    let t = SettingsStore(defaults: d)
    #expect(t.appearance == .dark)
    #expect(t.logoStyle == .light)
}

@Test func unknownStoredThemeFallsBackToSystem() {
    let d = freshDefaults()
    d.set("purple", forKey: "appearance")
    #expect(SettingsStore(defaults: d).appearance == .system)
}

@Test func themeMessageForPhone() {
    #expect(themeMessage(ui: .system, logo: .dark) == ##"{"t":"theme","ui":"system","logo":"dark","laser":"#ff3b30"}"##)
    #expect(themeMessage(ui: .light, logo: .light, laser: LaserColor(hex: "#30D158")!)
        == ##"{"t":"theme","ui":"light","logo":"light","laser":"#30d158"}"##)
}
