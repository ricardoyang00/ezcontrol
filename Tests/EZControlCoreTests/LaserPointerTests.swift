import CoreGraphics
import Testing
@testable import EZControlCore

let laserDisplays = [CGRect(x: 0, y: 0, width: 1440, height: 900)]

@Test func laserStartsHiddenAtCenterOfMainDisplay() {
    let l = LaserPointer(displays: laserDisplays)
    #expect(!l.visible)
    #expect(l.position == CGPoint(x: 720, y: 450))
}

@Test func laserShowsAndHides() {
    var l = LaserPointer(displays: laserDisplays)
    l.setVisible(true)
    #expect(l.visible)
    l.setVisible(false)
    #expect(!l.visible)
}

@Test func laserMovesAndClampsToDisplays() {
    var l = LaserPointer(displays: laserDisplays)
    l.move(dx: 10, dy: -20, within: laserDisplays)
    #expect(l.position == CGPoint(x: 730, y: 430))
    l.move(dx: 5000, dy: 5000, within: laserDisplays)
    #expect(l.position == CGPoint(x: 1439, y: 899))
}

@Test func laserRemembersPositionBetweenUses() {
    var l = LaserPointer(displays: laserDisplays)
    l.setVisible(true)
    l.move(dx: 100, dy: 0, within: laserDisplays)
    l.setVisible(false)
    l.setVisible(true)
    #expect(l.position == CGPoint(x: 820, y: 450))
}
