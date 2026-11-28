import Testing
@testable import EZControlCore

@Test func pressPostsOnlyOnChange() {
    var s = ButtonState()
    let r1 = s.press(.left, down: true)
    #expect(r1)
    let r2 = s.press(.left, down: true)
    #expect(!r2)
    let r3 = s.press(.left, down: false)
    #expect(r3)
    let r4 = s.press(.left, down: false)
    #expect(!r4)
}

@Test func dragButtonFollowsHeldButton() {
    var s = ButtonState()
    #expect(s.dragButton == nil)
    _ = s.press(.right, down: true)
    #expect(s.dragButton == .right)
    _ = s.press(.left, down: true)
    #expect(s.dragButton == .left)
}

/// Regression: a click's mouse-up releases the button on the Mac, so a held state must clear;
/// otherwise every later move is posted as a drag and re-presses the button system-wide.
@Test func clickWhileHeldClearsHeldState() {
    var s = ButtonState()
    _ = s.press(.left, down: true)
    s.clicked(.left)
    #expect(s.dragButton == nil)
    let r5 = s.press(.left, down: true)
    #expect(r5)
}
