import Foundation
import Testing
@testable import EZControlCore

/// RFC 6455 §5.7: masked text frame containing "Hello".
let maskedHello = Data([0x81, 0x85, 0x37, 0xfa, 0x21, 0x3d, 0x7f, 0x9f, 0x4d, 0x51, 0x58])

@Test func decodesMaskedTextFrame() throws {
    var d = WebSocketDecoder()
    #expect(try d.append(maskedHello) == [.text("Hello")])
}

@Test func decodesFrameFedByteByByte() throws {
    var d = WebSocketDecoder()
    var frames: [WSFrame] = []
    for b in maskedHello { frames += try d.append(Data([b])) }
    #expect(frames == [.text("Hello")])
}

@Test func decodesTwoFramesInOneRead() throws {
    var d = WebSocketDecoder()
    #expect(try d.append(maskedHello + maskedHello) == [.text("Hello"), .text("Hello")])
}

@Test func decodesExtended16BitLength() throws {
    let payload = Data(repeating: 0x61, count: 300)
    var frame = Data([0x81, 0xFE, 0x01, 0x2C, 0, 0, 0, 0]) // mask key zero
    frame += payload
    var d = WebSocketDecoder()
    #expect(try d.append(frame) == [.text(String(repeating: "a", count: 300))])
}

@Test func decodesPingAndClose() throws {
    var d = WebSocketDecoder()
    #expect(try d.append(Data([0x89, 0x80, 1, 2, 3, 4])) == [.ping(Data())])
    #expect(try d.append(Data([0x88, 0x80, 1, 2, 3, 4])) == [.close])
}

@Test func unmaskedClientFrameThrows() {
    var d = WebSocketDecoder()
    #expect(throws: WebSocketError.self) { try d.append(Data([0x81, 0x02, 0x68, 0x69])) }
}

@Test func oversizedFrameThrows() {
    var d = WebSocketDecoder()
    // 64-bit length of 1 MB
    let header = Data([0x81, 0xFF, 0, 0, 0, 0, 0, 0x10, 0, 0, 0, 0, 0, 0])
    #expect(throws: WebSocketError.self) { try d.append(header) }
}

@Test func encodesServerTextFrame() {
    #expect(encodeWSFrame(text: "hi") == Data([0x81, 0x02, 0x68, 0x69]))
}
