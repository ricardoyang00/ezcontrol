import Testing
@testable import EZControlCore

private func prefs(_ values: [String: Int], dock: [String: Int] = [:], global: [String: Int] = [:]) -> TrackpadPrefs {
    TrackpadPrefs { domain, key in
        switch domain {
        case TrackpadPrefs.trackpadDomain: values[key]
        case TrackpadPrefs.dockDomain: dock[key]
        default: global[key]
        }
    }
}

private func swipe(_ f: Int, _ d: SwipeDirection) -> Swipe { Swipe(fingers: f, direction: d) }

@Test func missingSettingsUseMacOSDefaults() {
    let p = prefs([:])
    #expect(p == TrackpadPrefs())
    #expect(p.naturalScrolling && p.momentumScrolling && p.pinchToZoom && p.rotate && p.smartZoom)
    #expect(!p.threeFingerDrag && !p.lookUpThreeFingerTap && p.cornerSecondaryClick == 0)
    #expect(p.action(for: swipe(3, .left)) == .nextSpace)
    #expect(p.action(for: swipe(3, .right)) == .previousSpace)
    #expect(p.action(for: swipe(3, .up)) == .missionControl)
    #expect(p.action(for: swipe(3, .down)) == .exitMissionControl)
    #expect(p.action(for: swipe(4, .left)) == nil)
    #expect(p.action(for: swipe(4, .pinchIn)) == .launchpad)
    #expect(p.action(for: swipe(4, .spread)) == .showDesktop)
}

@Test func threeFingerDragMovesSwipesToFourFingers() {
    // The settings on a Mac with Accessibility → three-finger drag turned on.
    let p = prefs(["TrackpadThreeFingerDrag": 1, "TrackpadThreeFingerHorizSwipeGesture": 0,
                   "TrackpadFourFingerHorizSwipeGesture": 2, "TrackpadThreeFingerVertSwipeGesture": 0,
                   "TrackpadFourFingerVertSwipeGesture": 2, "TrackpadThreeFingerTapGesture": 2],
                  dock: ["showAppExposeGestureEnabled": 0, "showDesktopGestureEnabled": 0])
    #expect(p.threeFingerDrag && p.lookUpThreeFingerTap)
    #expect(p.action(for: swipe(3, .left)) == nil)
    #expect(p.action(for: swipe(3, .up)) == nil)
    #expect(p.action(for: swipe(4, .left)) == .nextSpace)
    #expect(p.action(for: swipe(4, .up)) == .missionControl)
    #expect(p.action(for: swipe(4, .spread)) == nil)
    #expect(p.action(for: swipe(4, .pinchIn)) == .launchpad)
}

@Test func threeFingerDragWinsOverStaleThreeFingerSwipes() {
    let p = prefs(["TrackpadThreeFingerDrag": 1, "TrackpadThreeFingerHorizSwipeGesture": 2, "TrackpadThreeFingerVertSwipeGesture": 2])
    #expect(p.spacesSwipeFingers == 4 && p.verticalSwipeFingers == 4)
}

@Test func threeFingerPageSwipes() {
    let p = prefs(["TrackpadThreeFingerHorizSwipeGesture": 1])
    #expect(p.pageSwipe == .twoOrThree)
    #expect(p.action(for: swipe(3, .right)) == .back)
    #expect(p.action(for: swipe(3, .left)) == .forward)
    #expect(p.action(for: swipe(4, .left)) == .nextSpace)
    let onlyThree = prefs(["TrackpadThreeFingerHorizSwipeGesture": 1], global: ["AppleEnableSwipeNavigateWithScrolls": 0])
    #expect(onlyThree.pageSwipe == .threeFingers)
}

@Test func appExposeAndDisabledGestures() {
    let p = prefs(["TrackpadPinch": 0, "TrackpadRotate": 0, "TrackpadTwoFingerDoubleTapGesture": 0,
                   "TrackpadFourFingerPinchGesture": 0, "TrackpadFiveFingerPinchGesture": 0,
                   "TrackpadMomentumScroll": 0, "TrackpadCornerSecondaryClick": 2],
                  dock: ["showAppExposeGestureEnabled": 1, "showMissionControlGestureEnabled": 0],
                  global: ["com.apple.swipescrolldirection": 0])
    #expect(!p.pinchToZoom && !p.rotate && !p.smartZoom && !p.momentumScrolling && !p.naturalScrolling)
    #expect(p.cornerSecondaryClick == 2)
    #expect(p.action(for: swipe(3, .down)) == .appExpose)
    #expect(p.action(for: swipe(3, .up)) == nil)
    #expect(p.action(for: swipe(4, .pinchIn)) == nil)
}

@Test func phoneMessageCarriesRecognitionSettings() {
    var p = TrackpadPrefs()
    p.threeFingerDrag = true
    p.cornerSecondaryClick = 1
    #expect(p.phoneMessage == #"{"corner":1,"drag3":true,"dragLock":false,"lookUp":false,"pinch":true,"rotate":true,"smartZoom":true,"t":"prefs"}"#)
}
