import Testing
@testable import EZControlCore

@Test func laserColorParsesHex() {
    let c = LaserColor(hex: "#FF3B30")
    #expect(c?.hex == "#ff3b30")
    #expect(LaserColor(hex: "30d158")?.hex == "#30d158")
    #expect(c?.red == 1)
    #expect(c?.blue == 48.0 / 255)
}

@Test func laserColorRejectsJunk() {
    for bad in ["", "#fff", "#gg0000", "#ff3b300", "red", "#ff 3b3"] {
        #expect(LaserColor(hex: bad) == nil, "\(bad)")
    }
}

@Test func laserColorFromComponentsClampsAndRounds() {
    #expect(LaserColor(red: 1, green: 0, blue: 0.5).hex == "#ff0080")
    #expect(LaserColor(red: 2, green: -1, blue: 0).hex == "#ff0000")
}

@Test func laserColorLightensTowardWhite() {
    #expect(LaserColor.red.lightened(1).hex == "#ffffff")
    #expect(LaserColor.red.lightened(0) == .red)
}

@Test func laserPresetsAreDistinctAndStartWithRed() {
    #expect(LaserColor.presets.first?.color == .default)
    #expect(Set(LaserColor.presets.map(\.color.hex)).count == LaserColor.presets.count)
}

@Test func laserColorPersistsAndDefaultsToRed() {
    let d = freshDefaults()
    #expect(SettingsStore(defaults: d).laserColor == .red)
    SettingsStore(defaults: d).laserColor = LaserColor(hex: "#0a84ff")!
    #expect(SettingsStore(defaults: d).laserColor.hex == "#0a84ff")
    d.set("not a color", forKey: "laserColor")
    #expect(SettingsStore(defaults: d).laserColor == .red)
}
