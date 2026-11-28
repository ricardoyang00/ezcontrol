import CryptoKit
import Foundation

public struct HTTPRequest: Equatable, Sendable {
    public let method: String
    public let path: String
    /// Header names are lowercased.
    public let headers: [String: String]

    static let maxHeadSize = 16 * 1024

    /// Returns the request and the number of bytes it occupied, or nil if the head is incomplete.
    public static func parse(_ data: Data) -> (HTTPRequest, Int)? {
        guard let end = data.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        let head = String(decoding: data[data.startIndex..<end.lowerBound], as: UTF8.self)
        var lines = head.components(separatedBy: "\r\n")
        let parts = lines.removeFirst().split(separator: " ")
        guard parts.count >= 2 else { return nil }
        var headers: [String: String] = [:]
        for line in lines {
            guard let colon = line.firstIndex(of: ":") else { continue }
            headers[line[..<colon].lowercased()] = line[line.index(after: colon)...]
                .trimmingCharacters(in: .whitespaces)
        }
        let path = String(parts[1].split(separator: "?", maxSplits: 1).first ?? "/")
        return (HTTPRequest(method: String(parts[0]), path: path, headers: headers),
                end.upperBound - data.startIndex)
    }
}

public func websocketAccept(key: String) -> String {
    let digest = Insecure.SHA1.hash(data: Data((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))
    return Data(digest).base64EncodedString()
}

public func httpResponse(status: Int, contentType: String, body: Data) -> Data {
    let reason = [200: "OK", 400: "Bad Request", 404: "Not Found"][status] ?? "Error"
    let head = "HTTP/1.1 \(status) \(reason)\r\n"
        + "Content-Type: \(contentType)\r\n"
        + "Content-Length: \(body.count)\r\n"
        + "Cache-Control: no-store\r\n"
        + "Connection: close\r\n\r\n"
    return Data(head.utf8) + body
}

public func websocketUpgradeResponse(key: String) -> Data {
    Data(("HTTP/1.1 101 Switching Protocols\r\n"
        + "Upgrade: websocket\r\nConnection: Upgrade\r\n"
        + "Sec-WebSocket-Accept: \(websocketAccept(key: key))\r\n\r\n").utf8)
}
