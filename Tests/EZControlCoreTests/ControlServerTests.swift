import Foundation
import Testing
@testable import EZControlCore

final class RecordingSink: InputSink, @unchecked Sendable {
    private let lock = NSLock()
    private var _messages: [ControlMessage] = []
    var messages: [ControlMessage] { lock.withLock { _messages } }
    func handle(_ message: ControlMessage) { lock.withLock { _messages.append(message) } }
}

func randomPort() -> UInt16 { UInt16.random(in: 20000...40000) }

/// Polls until `condition` holds or 3 s pass.
func eventually(_ condition: () -> Bool) async -> Bool {
    for _ in 0..<60 {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(50))
    }
    return condition()
}

struct Harness {
    let port = randomPort()
    let sink = RecordingSink()
    let server: ControlServer

    init(code: String = "123456") throws {
        server = ControlServer(port: port, pairing: PairingSession(code: code), sink: sink)
        try server.start()
    }

    func socket() -> URLSessionWebSocketTask {
        let t = URLSession.shared.webSocketTask(with: URL(string: "ws://127.0.0.1:\(port)/ws")!)
        t.resume()
        return t
    }
}

func receiveText(_ t: URLSessionWebSocketTask) async throws -> String {
    if case .string(let s) = try await t.receive() { return s }
    return ""
}

@Test func servesWebPage() async throws {
    let h = try Harness(); defer { h.server.stop() }
    let (data, resp) = try await URLSession.shared.data(from: URL(string: "http://127.0.0.1:\(h.port)/")!)
    #expect((resp as? HTTPURLResponse)?.statusCode == 200)
    #expect(String(decoding: data, as: UTF8.self).contains("<html"))
}

@Test func unknownPathIs404() async throws {
    let h = try Harness(); defer { h.server.stop() }
    let (_, resp) = try await URLSession.shared.data(from: URL(string: "http://127.0.0.1:\(h.port)/nope")!)
    #expect((resp as? HTTPURLResponse)?.statusCode == 404)
}

@Test func inputBeforeAuthIsIgnored() async throws {
    let h = try Harness(); defer { h.server.stop() }
    let ws = h.socket()
    try await ws.send(.string(#"{"t":"move","dx":5,"dy":5}"#))
    try await ws.send(.string(#"{"t":"auth","code":"000000"}"#))
    #expect(try await receiveText(ws).contains(#""ok":false"#))
    #expect(h.sink.messages.isEmpty)
}

@Test func inputAfterAuthReachesSink() async throws {
    let h = try Harness(); defer { h.server.stop() }
    let ws = h.socket()
    try await ws.send(.string(#"{"t":"auth","code":"123456"}"#))
    #expect(try await receiveText(ws).contains(#""ok":true"#))
    try await ws.send(.string(#"{"t":"move","dx":5,"dy":-2}"#))
    #expect(await eventually { h.sink.messages == [.move(dx: 5, dy: -2)] })
}

@Test func reportsAuthenticatedClientCount() async throws {
    let counts = RecordingCounts()
    let h = try Harness(); defer { h.server.stop() }
    h.server.onClientsChanged = { counts.append($0) }
    let ws = h.socket()
    try await ws.send(.string(#"{"t":"auth","code":"123456"}"#))
    _ = try await receiveText(ws)
    #expect(await eventually { counts.values.last == 1 })
    ws.cancel(with: .goingAway, reason: nil)
    #expect(await eventually { counts.values.last == 0 })
}

@Test func closesAfterFiveWrongCodes() async throws {
    let h = try Harness(); defer { h.server.stop() }
    let ws = h.socket()
    for _ in 0..<5 {
        try await ws.send(.string(#"{"t":"auth","code":"000000"}"#))
        _ = try await receiveText(ws)
    }
    await #expect(throws: (any Error).self) { _ = try await ws.receive() }
}

@Test func stopDisconnectsClientsAndRestartWorks() async throws {
    let h = try Harness(); defer { h.server.stop() }
    let ws = h.socket()
    try await ws.send(.string(#"{"t":"auth","code":"123456"}"#))
    _ = try await receiveText(ws)
    h.server.stop()
    await #expect(throws: (any Error).self) { _ = try await ws.receive() }
    try h.server.start()
    let (_, resp) = try await URLSession.shared.data(from: URL(string: "http://127.0.0.1:\(h.port)/")!)
    #expect((resp as? HTTPURLResponse)?.statusCode == 200)
}

@Test func startFailsWhenPortBusy() throws {
    let h = try Harness(); defer { h.server.stop() }
    let other = ControlServer(port: h.port, pairing: PairingSession(), sink: RecordingSink())
    #expect(throws: (any Error).self) { try other.start() }
}

final class RecordingCounts: @unchecked Sendable {
    private let lock = NSLock()
    private var _values: [Int] = []
    var values: [Int] { lock.withLock { _values } }
    func append(_ v: Int) { lock.withLock { _values.append(v) } }
}
