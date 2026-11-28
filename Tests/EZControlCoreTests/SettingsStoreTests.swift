import Foundation
import Testing
@testable import EZControlCore

func freshDefaults() -> UserDefaults {
    let name = "ezcontrol.tests.\(UUID().uuidString)"
    let d = UserDefaults(suiteName: name)!
    d.removePersistentDomain(forName: name)
    return d
}

@Test func defaultsAreSensible() {
    let s = SettingsStore(defaults: freshDefaults())
    #expect(s.port == 8765)
    #expect(s.enableAtLaunch == false)
    #expect(s.keepSameCode == false)
    #expect(s.reverseScroll == false)
}

@Test func valuesPersistAcrossInstances() {
    let d = freshDefaults()
    let a = SettingsStore(defaults: d)
    a.port = 9000; a.enableAtLaunch = true; a.keepSameCode = true; a.reverseScroll = true
    let b = SettingsStore(defaults: d)
    #expect(b.port == 9000)
    #expect(b.enableAtLaunch && b.keepSameCode && b.reverseScroll)
}

@Test func privilegedOrZeroPortFallsBackToDefault() {
    let s = SettingsStore(defaults: freshDefaults())
    s.port = 80
    #expect(s.port == 8765)
    s.port = 0
    #expect(s.port == 8765)
}

@Test func newCodeEachTimeByDefault() {
    let s = SettingsStore(defaults: freshDefaults())
    let codes = Set((0..<20).map { _ in s.pairingCode() })
    #expect(codes.count > 1)
}

@Test func keepSameCodeReusesSavedCode() {
    let d = freshDefaults()
    let s = SettingsStore(defaults: d)
    s.keepSameCode = true
    let first = s.pairingCode()
    #expect(first.count == 6)
    #expect(s.pairingCode() == first)
    #expect(SettingsStore(defaults: d).pairingCode() == first)
}

@Test func resetSavedCodeMakesANewOne() {
    let s = SettingsStore(defaults: freshDefaults())
    s.keepSameCode = true
    let first = s.pairingCode()
    var changed = false
    for _ in 0..<5 { s.resetSavedCode(); if s.pairingCode() != first { changed = true; break } }
    #expect(changed)
}

/// Regression: ticking "Keep the same code" while control is on must keep the code
/// currently on screen, not mint a new one on the next turn-on.
@Test func turningOnKeepSameCodeKeepsTheCurrentCode() {
    let d = freshDefaults()
    let s = SettingsStore(defaults: d)
    let onScreen = s.pairingCode()          // session started with keep = off
    s.setKeepSameCode(true, currentCode: onScreen)
    #expect(s.pairingCode() == onScreen)
    #expect(SettingsStore(defaults: d).pairingCode() == onScreen)
}

@Test func turningOffKeepSameCodeForgetsIt() {
    let d = freshDefaults()
    let s = SettingsStore(defaults: d)
    s.setKeepSameCode(true, currentCode: "123456")
    s.setKeepSameCode(false, currentCode: "123456")
    #expect(!s.keepSameCode)
    #expect(d.string(forKey: "savedCode") == nil)
}
