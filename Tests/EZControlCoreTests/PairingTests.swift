import Foundation
import Testing
@testable import EZControlCore

final class Clock: @unchecked Sendable {
    var now = Date(timeIntervalSince1970: 1_000_000)
}

@Test func verifyCorrectCode() {
    let s = PairingSession(code: "123456")
    #expect(s.verify("123456") == .ok)
}

@Test func verifyWrongCode() {
    let s = PairingSession(code: "123456")
    #expect(s.verify("000000") == .wrong)
}

@Test func verifyTrimsWhitespace() {
    let s = PairingSession(code: "123456")
    #expect(s.verify(" 123456 ") == .ok)
}

@Test func locksAfterTenWrongThenUnlocksAfter60s() {
    let clock = Clock()
    let s = PairingSession(code: "123456", now: { clock.now })
    for _ in 0..<9 { #expect(s.verify("999999") == .wrong) }
    #expect(s.verify("999999") == .locked)
    #expect(s.verify("123456") == .locked)
    clock.now += 61
    #expect(s.verify("123456") == .ok)
}

@Test func randomCodeIsSixDigits() {
    for _ in 0..<1000 {
        let c = PairingSession.randomCode()
        #expect(c.count == 6)
        #expect(c.allSatisfy { $0.isASCII && $0.isNumber })
    }
}

@Test func defaultInitGeneratesCode() {
    #expect(PairingSession().code.count == 6)
}
