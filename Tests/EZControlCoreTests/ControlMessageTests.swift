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
