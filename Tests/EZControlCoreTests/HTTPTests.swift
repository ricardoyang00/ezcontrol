import Foundation
import Testing
@testable import EZControlCore

@Test func websocketAcceptMatchesRFC6455Example() {
    #expect(websocketAccept(key: "dGhlIHNhbXBsZSBub25jZQ==") == "s3pPLMBiTxaQ9kYGzzhZRbK+xOo=")
}

@Test func parsesUpgradeRequest() throws {
    let raw = "GET /ws HTTP/1.1\r\nHost: 1.2.3.4:8765\r\nUpgrade: websocket\r\nSec-WebSocket-Key: abc==\r\n\r\n"
    let (req, consumed) = try #require(HTTPRequest.parse(Data(raw.utf8)))
    #expect(req.method == "GET")
    #expect(req.path == "/ws")
    #expect(req.headers["upgrade"] == "websocket")
    #expect(req.headers["sec-websocket-key"] == "abc==")
    #expect(consumed == raw.utf8.count)
}

@Test func incompleteRequestReturnsNil() {
    #expect(HTTPRequest.parse(Data("GET / HTTP/1.1\r\nHost: x\r\n".utf8)) == nil)
}

@Test func pathDropsQueryString() throws {
    let (req, _) = try #require(HTTPRequest.parse(Data("GET /?a=1 HTTP/1.1\r\n\r\n".utf8)))
    #expect(req.path == "/")
}

@Test func responseHasStatusAndLength() {
    let s = String(decoding: httpResponse(status: 200, contentType: "text/html", body: Data("hi".utf8)), as: UTF8.self)
    #expect(s.hasPrefix("HTTP/1.1 200 OK\r\n"))
    #expect(s.contains("Content-Length: 2\r\n"))
    #expect(s.hasSuffix("\r\n\r\nhi"))
}
