import Foundation

public enum WSFrame: Equatable, Sendable {
    case text(String)
    case ping(Data)
    case close
}

public enum WebSocketError: Error {
    case unmasked, tooLarge, unsupported
}

/// Incremental decoder for client→server frames (always masked per RFC 6455).
/// Fragmented messages are not needed by our client and are rejected.
public struct WebSocketDecoder: Sendable {
    public static let maxPayload = 64 * 1024
    private var buffer = Data()

    public init() {}

    public mutating func append(_ data: Data) throws -> [WSFrame] {
        buffer.append(data)
        var frames: [WSFrame] = []
        while let frame = try next() {
            if let frame { frames.append(frame) }
        }
        return frames
    }

    /// nil = need more bytes; .some(nil) = consumed a frame we ignore (pong/binary).
    private mutating func next() throws -> WSFrame?? {
        let b = [UInt8](buffer.prefix(14))
        guard b.count >= 2 else { return nil }
        let fin = b[0] & 0x80 != 0
        let opcode = b[0] & 0x0F
        guard b[1] & 0x80 != 0 else { throw WebSocketError.unmasked }
        var len = Int(b[1] & 0x7F)
        var offset = 2
        if len == 126 {
            guard b.count >= 4 else { return nil }
            len = Int(b[2]) << 8 | Int(b[3])
            offset = 4
        } else if len == 127 {
            guard b.count >= 10 else { return nil }
            var l: UInt64 = 0
            for i in 2..<10 { l = l << 8 | UInt64(b[i]) }
            guard l <= UInt64(Self.maxPayload) else { throw WebSocketError.tooLarge }
            len = Int(l)
            offset = 10
        }
        guard len <= Self.maxPayload else { throw WebSocketError.tooLarge }
        guard buffer.count >= offset + 4 + len else { return nil }

        let start = buffer.startIndex
        let mask = [UInt8](buffer[(start + offset)..<(start + offset + 4)])
        var payload = [UInt8](buffer[(start + offset + 4)..<(start + offset + 4 + len)])
        for i in payload.indices { payload[i] ^= mask[i % 4] }
        buffer = Data(buffer[(start + offset + 4 + len)...])

        guard fin, opcode != 0 else { throw WebSocketError.unsupported }
        switch opcode {
        case 0x1: return .some(.text(String(decoding: payload, as: UTF8.self)))
        case 0x8: return .some(.close)
        case 0x9: return .some(.ping(Data(payload)))
        default: return .some(nil)
        }
    }
}

private func encodeFrame(opcode: UInt8, payload: Data) -> Data {
    var out = Data([0x80 | opcode])
    if payload.count < 126 {
        out.append(UInt8(payload.count))
    } else if payload.count <= 0xFFFF {
        out.append(126)
        out.append(UInt8(payload.count >> 8)); out.append(UInt8(payload.count & 0xFF))
    } else {
        out.append(127)
        for i in (0..<8).reversed() { out.append(UInt8((payload.count >> (i * 8)) & 0xFF)) }
    }
    return out + payload
}

public func encodeWSFrame(text: String) -> Data { encodeFrame(opcode: 0x1, payload: Data(text.utf8)) }
public func encodePong(_ payload: Data) -> Data { encodeFrame(opcode: 0xA, payload: payload) }
public func encodeClose() -> Data { encodeFrame(opcode: 0x8, payload: Data()) }
