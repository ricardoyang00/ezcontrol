import Testing
@testable import EZControlCore

@Test func parsesAuth() {
    #expect(ControlMessage.parse(#"{"t":"auth","code":"123456"}"#) == .auth(code: "123456"))
}

@Test func parsesMove() {
    #expect(ControlMessage.parse(#"{"t":"move","dx":3,"dy":-1.5}"#) == .move(dx: 3, dy: -1.5))
}

@Test func parsesClick() {
    #expect(ControlMessage.parse(#"{"t":"click","b":"left","n":2}"#) == .click(button: .left, count: 2))
    #expect(ControlMessage.parse(#"{"t":"click","b":"right"}"#) == .click(button: .right, count: 1))
}

@Test func parsesButton() {
    #expect(ControlMessage.parse(#"{"t":"btn","b":"left","down":true}"#) == .button(button: .left, down: true))
}

@Test func parsesScroll() {
    #expect(ControlMessage.parse(#"{"t":"scroll","dx":0,"dy":-12}"#) == .scroll(dx: 0, dy: -12))
}

@Test func parsesTrackpadScrollPhases() {
    #expect(ControlMessage.parse(#"{"t":"scroll","dx":1,"dy":-2,"p":"begin"}"#) == .scroll(dx: 1, dy: -2, phase: .begin))
    #expect(ControlMessage.parse(#"{"t":"scroll","dx":0,"dy":3,"p":"change"}"#) == .scroll(dx: 0, dy: 3, phase: .change))
    #expect(ControlMessage.parse(#"{"t":"scroll","dx":0,"dy":9.5,"p":"end"}"#) == .scroll(dx: 0, dy: 9.5, phase: .end))
    #expect(ControlMessage.parse(#"{"t":"scroll","dx":0,"dy":1,"p":"sideways"}"#) == nil)
    #expect(ControlMessage.parse(#"{"t":"touch"}"#) == .touch)
}

@Test func parsesPinchRotateAndTaps() {
    #expect(ControlMessage.parse(#"{"t":"zoom","m":0.05,"p":"change"}"#) == .zoom(magnification: 0.05, phase: .change))
    #expect(ControlMessage.parse(#"{"t":"zoom","m":50,"p":"change"}"#) == .zoom(magnification: 2, phase: .change))
    #expect(ControlMessage.parse(#"{"t":"zoom","m":0.1}"#) == nil)
    #expect(ControlMessage.parse(#"{"t":"rotate","r":-4.5,"p":"begin"}"#) == .rotate(degrees: -4.5, phase: .begin))
    #expect(ControlMessage.parse(#"{"t":"rotate","r":900,"p":"change"}"#) == .rotate(degrees: 180, phase: .change))
    #expect(ControlMessage.parse(#"{"t":"smartzoom"}"#) == .smartZoom)
    #expect(ControlMessage.parse(#"{"t":"lookup"}"#) == .lookUp)
}

@Test func parsesSwipes() {
    #expect(ControlMessage.parse(#"{"t":"swipe","f":3,"d":"left"}"#) == .swipe(Swipe(fingers: 3, direction: .left)))
    #expect(ControlMessage.parse(#"{"t":"swipe","f":4,"d":"in"}"#) == .swipe(Swipe(fingers: 4, direction: .pinchIn)))
    #expect(ControlMessage.parse(#"{"t":"swipe","f":5,"d":"out"}"#) == .swipe(Swipe(fingers: 4, direction: .spread)))
    #expect(ControlMessage.parse(#"{"t":"swipe","f":2,"d":"left"}"#) == nil)
    #expect(ControlMessage.parse(#"{"t":"swipe","f":3,"d":"diagonal"}"#) == nil)
}

@Test func parsesKeys() {
    #expect(ControlMessage.parse(#"{"t":"key","k":"next"}"#) == .key(.next))
    #expect(ControlMessage.parse(#"{"t":"key","k":"prev"}"#) == .key(.prev))
    #expect(ControlMessage.parse(#"{"t":"key","k":"escape"}"#) == .key(.escape))
}

@Test func rejectsMalformed() {
    #expect(ControlMessage.parse("garbage") == nil)
    #expect(ControlMessage.parse(#"{"t":"move"}"#) == nil)
    #expect(ControlMessage.parse(#"{"t":"key","k":"rm -rf"}"#) == nil)
    #expect(ControlMessage.parse(#"{"t":"click","b":"middle"}"#) == nil)
    #expect(ControlMessage.parse("[1,2]") == nil)
    #expect(ControlMessage.parse(String(repeating: "a", count: 100_000)) == nil)
}

@Test func clampsHugeDeltas() {
    #expect(ControlMessage.parse(#"{"t":"move","dx":1e9,"dy":-1e9}"#) == .move(dx: 2000, dy: -2000))
    #expect(ControlMessage.parse(#"{"t":"click","b":"left","n":50}"#) == .click(button: .left, count: 3))
}

@Test func blackScreenKeyIsGone() {
    #expect(ControlMessage.parse(#"{"t":"key","k":"black"}"#) == nil)
}

@Test func parsesLaserOnOff() {
    #expect(ControlMessage.parse(#"{"t":"laser","on":true}"#) == .laser(on: true))
    #expect(ControlMessage.parse(#"{"t":"laser","on":false}"#) == .laser(on: false))
}

@Test func parsesLaserMove() {
    #expect(ControlMessage.parse(#"{"t":"laser","dx":4,"dy":-2}"#) == .laserMove(dx: 4, dy: -2))
    #expect(ControlMessage.parse(#"{"t":"laser"}"#) == nil)
}
