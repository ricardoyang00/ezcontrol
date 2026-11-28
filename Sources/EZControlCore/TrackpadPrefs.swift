import Foundation

/// The Mac's own Trackpad settings (System Settings → Trackpad, plus Accessibility's
/// three-finger drag), so the phone behaves like the trackpad the user is used to.
///
/// The phone can't be pressed down like a real trackpad, so a few things are always on:
/// tap to click, two-finger tap to right-click, and double-tap-and-hold to drag.
public struct TrackpadPrefs: Equatable, Sendable {
    public enum PageSwipe: Equatable, Sendable { case off, twoFingers, threeFingers, twoOrThree }

    public var naturalScrolling = true
    public var momentumScrolling = true
    public var pinchToZoom = true
    public var smartZoom = true
    public var rotate = true
    /// 0 = off, 1 = bottom-left corner, 2 = bottom-right corner.
    public var cornerSecondaryClick = 0
    public var lookUpThreeFingerTap = false
    public var threeFingerDrag = false
    public var dragLock = false
    public var pageSwipe = PageSwipe.twoFingers
    /// Finger count (3 or 4) for swiping between full-screen apps and Spaces, or nil if off.
    public var spacesSwipeFingers: Int? = 3
    /// Finger count (3 or 4) for Mission Control and App Exposé swipes, or nil if off.
    public var verticalSwipeFingers: Int? = 3
    public var missionControl = true
    public var appExpose = false
    public var launchpad = true
    public var showDesktop = true

    public init() {}

    public static let trackpadDomain = "com.apple.AppleMultitouchTrackpad"
    public static let dockDomain = "com.apple.dock"
    public static let globalDomain = "Apple Global Domain"

    /// Builds prefs from `read(domain, key)`, falling back to macOS's defaults for missing keys.
    public init(read: (_ domain: String, _ key: String) -> Any?) {
        func int(_ key: String, in domain: String = TrackpadPrefs.trackpadDomain) -> Int? {
            (read(domain, key) as? NSNumber)?.intValue
        }
        func bool(_ key: String, in domain: String = TrackpadPrefs.trackpadDomain, default fallback: Bool) -> Bool {
            int(key, in: domain).map { $0 != 0 } ?? fallback
        }
        let defaults = TrackpadPrefs()
        naturalScrolling = bool("com.apple.swipescrolldirection", in: Self.globalDomain, default: defaults.naturalScrolling)
        momentumScrolling = bool("TrackpadMomentumScroll", default: defaults.momentumScrolling)
        pinchToZoom = bool("TrackpadPinch", default: defaults.pinchToZoom)
        smartZoom = bool("TrackpadTwoFingerDoubleTapGesture", default: defaults.smartZoom)
        rotate = bool("TrackpadRotate", default: defaults.rotate)
        cornerSecondaryClick = int("TrackpadCornerSecondaryClick").flatMap { [1, 2].contains($0) ? $0 : nil } ?? 0
        lookUpThreeFingerTap = int("TrackpadThreeFingerTapGesture") == 2
        threeFingerDrag = bool("TrackpadThreeFingerDrag", default: false)
        dragLock = bool("DragLock", default: false)

        let threeHoriz = int("TrackpadThreeFingerHorizSwipeGesture") ?? 2
        let fourHoriz = int("TrackpadFourFingerHorizSwipeGesture") ?? 2
        let threeVert = int("TrackpadThreeFingerVertSwipeGesture") ?? 2
        let fourVert = int("TrackpadFourFingerVertSwipeGesture") ?? 2
        let twoFingerPages = bool("AppleEnableSwipeNavigateWithScrolls", in: Self.globalDomain, default: true)
        let threeFingerPages = threeHoriz == 1 && !threeFingerDrag
        pageSwipe = switch (twoFingerPages, threeFingerPages) {
        case (true, true): .twoOrThree
        case (true, false): .twoFingers
        case (false, true): .threeFingers
        case (false, false): .off
        }
        // Three-finger drag takes over three-finger swipes, exactly like macOS.
        spacesSwipeFingers = threeHoriz == 2 && !threeFingerDrag ? 3 : fourHoriz == 2 ? 4 : nil
        verticalSwipeFingers = threeVert == 2 && !threeFingerDrag ? 3 : fourVert == 2 ? 4 : nil
        missionControl = bool("showMissionControlGestureEnabled", in: Self.dockDomain, default: true)
        appExpose = bool("showAppExposeGestureEnabled", in: Self.dockDomain, default: false)
        let thumbPinch = (int("TrackpadFourFingerPinchGesture") ?? 2) != 0 || (int("TrackpadFiveFingerPinchGesture") ?? 2) != 0
        launchpad = thumbPinch && bool("showLaunchpadGestureEnabled", in: Self.dockDomain, default: true)
        showDesktop = thumbPinch && bool("showDesktopGestureEnabled", in: Self.dockDomain, default: true)
    }

    /// Reads the current values from this Mac's preferences.
    public static func current() -> TrackpadPrefs {
        for domain in [trackpadDomain, dockDomain] { CFPreferencesAppSynchronize(domain as CFString) }
        CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
        return TrackpadPrefs { domain, key in
            let app = domain == globalDomain ? kCFPreferencesAnyApplication : domain as CFString
            return CFPreferencesCopyAppValue(key as CFString, app)
        }
    }

    /// What the phone needs to recognize gestures the way this Mac does.
    public var phoneMessage: String {
        let obj: [String: Any] = [
            "t": "prefs",
            "pinch": pinchToZoom, "rotate": rotate, "smartZoom": smartZoom,
            "corner": cornerSecondaryClick, "lookUp": lookUpThreeFingerTap,
            "drag3": threeFingerDrag, "dragLock": dragLock,
        ]
        let data = try! JSONSerialization.data(withJSONObject: obj, options: [.sortedKeys])
        return String(decoding: data, as: UTF8.self)
    }

    /// What a multi-finger swipe or pinch should do, given these settings.
    public func action(for swipe: Swipe) -> GestureAction? {
        switch swipe.direction {
        case .left, .right:
            // Content follows the fingers: swiping left reveals the Space / page on the right.
            if swipe.fingers == spacesSwipeFingers { return swipe.direction == .left ? .nextSpace : .previousSpace }
            if swipe.fingers == 3, pageSwipe == .threeFingers || pageSwipe == .twoOrThree {
                return swipe.direction == .left ? .forward : .back
            }
        case .up:
            if swipe.fingers == verticalSwipeFingers, missionControl { return .missionControl }
        case .down:
            if swipe.fingers == verticalSwipeFingers, appExpose { return .appExpose }
            if swipe.fingers == verticalSwipeFingers, missionControl { return .exitMissionControl }
        case .pinchIn:
            if swipe.fingers >= 4, launchpad { return .launchpad }
        case .spread:
            if swipe.fingers >= 4, showDesktop { return .showDesktop }
        }
        return nil
    }
}

public enum SwipeDirection: String, Sendable { case left, right, up, down, pinchIn = "in", spread = "out" }

public struct Swipe: Equatable, Sendable {
    public var fingers: Int
    public var direction: SwipeDirection
    public init(fingers: Int, direction: SwipeDirection) {
        self.fingers = fingers
        self.direction = direction
    }
}

public enum GestureAction: Equatable, Sendable {
    case back, forward, previousSpace, nextSpace
    case missionControl, exitMissionControl, appExpose, launchpad, showDesktop
}
