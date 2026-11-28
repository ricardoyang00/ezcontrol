import CoreGraphics
import Testing
@testable import EZControlCore

let laserDisplays = [CGRect(x: 0, y: 0, width: 1440, height: 900)]

@Test func laserStartsHidden() {
    let l = LaserPointer()
    #expect(!l.visible)
}

@Test func laserAppearsAtTheCursor() {
    var l = LaserPointer()
    l.show(at: CGPoint(x: 300, y: 200), within: laserDisplays)
    #expect(l.visible)
    #expect(l.position == CGPoint(x: 300, y: 200))
}

/// The laser drives the real cursor, so the dot simply follows the cursor's new position.
@Test func laserFollowsTheCursor() {
    var l = LaserPointer()
    l.show(at: CGPoint(x: 720, y: 450), within: laserDisplays)
    l.follow(CGPoint(x: 730, y: 430), within: laserDisplays)
    #expect(l.position == CGPoint(x: 730, y: 430))
    l.follow(CGPoint(x: 5000, y: 5000), within: laserDisplays)
    #expect(l.position == CGPoint(x: 1439, y: 899))
}

/// Each press starts again from wherever the Mac's pointer is now.
@Test func laserRestartsAtCursorEachTime() {
    var l = LaserPointer()
    l.show(at: CGPoint(x: 100, y: 100), within: laserDisplays)
    l.follow(CGPoint(x: 500, y: 100), within: laserDisplays)
    l.hide()
    #expect(!l.visible)
    l.show(at: CGPoint(x: 50, y: 60), within: laserDisplays)
    #expect(l.position == CGPoint(x: 50, y: 60))
}

@Test func laserCursorOffScreenIsClamped() {
    var l = LaserPointer()
    l.show(at: CGPoint(x: -10, y: 5000), within: laserDisplays)
    #expect(l.position == CGPoint(x: 0, y: 899))
}
