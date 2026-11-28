import Foundation
import Network

/// Receives authenticated input from phones.
public protocol InputSink: Sendable {
    func handle(_ message: ControlMessage)
}

public enum ControlServerError: Error, LocalizedError {
    case couldNotListen(String)
    public var errorDescription: String? {
        switch self { case .couldNotListen(let why): "Could not open the port: \(why)" }
    }
}

/// Serves the phone page over HTTP and controller input over a WebSocket, on one port.
/// All mutable state lives on `queue`.
public final class ControlServer: @unchecked Sendable {
    public static let maxWrongPerConnection = 5

    public let port: UInt16
    public var onClientsChanged: (@Sendable (Int) -> Void)?

    private let pairing: PairingSession
    private let sink: InputSink
    private let queue = DispatchQueue(label: "ezcontrol.server")
    private var listener: NWListener?
    private var clients: [ObjectIdentifier: Client] = [:]
    private var theme = themeMessage(ui: .system, logo: .system)
    private var prefs = TrackpadPrefs().phoneMessage

    public init(port: UInt16 = 8765, pairing: PairingSession, sink: InputSink) {
        self.port = port
        self.pairing = pairing
        self.sink = sink
    }

    /// Starts listening; blocks briefly so a busy port surfaces as a thrown error.
    public func start() throws {
        stop()
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        let listener: NWListener
        do {
            listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)
        } catch {
            throw ControlServerError.couldNotListen(error.localizedDescription)
        }
        let ready = DispatchSemaphore(value: 0)
        let failure = Box<String?>(nil)
        listener.stateUpdateHandler = { state in
            switch state {
            case .ready: ready.signal()
            case .failed(let e), .waiting(let e):
                failure.value = e.localizedDescription
                ready.signal()
            default: break
            }
        }
        listener.newConnectionHandler = { [weak self] conn in self?.accept(conn) }
        listener.start(queue: queue)
        if ready.wait(timeout: .now() + 3) == .timedOut { failure.value = "timed out" }
        listener.stateUpdateHandler = nil
        if let why = failure.value {
            listener.cancel()
            throw ControlServerError.couldNotListen(why)
        }
        queue.sync { self.listener = listener }
    }

    /// Sets the theme (and laser color) phones should use and pushes it to every paired phone.
    public func setTheme(ui: ThemeChoice, logo: ThemeChoice, laser: LaserColor = .default) {
        let message = themeMessage(ui: ui, logo: logo, laser: laser)
        queue.async {
            self.theme = message
            for c in self.clients.values where c.authenticated { c.send(text: message) }
        }
    }

    /// Sets the Mac's trackpad settings and pushes them to every paired phone.
    public func setTrackpadPrefs(_ newPrefs: TrackpadPrefs) {
        let message = newPrefs.phoneMessage
        queue.async {
            guard message != self.prefs else { return }
            self.prefs = message
            for c in self.clients.values where c.authenticated { c.send(text: message) }
        }
    }

    public func stop() {
        queue.sync {
            listener?.cancel()
            listener = nil
            for c in clients.values { c.close() }
            clients.removeAll()
        }
        onClientsChanged?(0)
    }

    // MARK: - Connections (on queue)

    private func accept(_ conn: NWConnection) {
        let client = Client(conn: conn, server: self)
        clients[ObjectIdentifier(client)] = client
        conn.stateUpdateHandler = { [weak self, weak client] state in
            guard let self, let client else { return }
            switch state {
            case .failed, .cancelled: self.remove(client)
            default: break
            }
        }
        conn.start(queue: queue)
        client.receive()
    }

    fileprivate func remove(_ client: Client) {
        guard clients.removeValue(forKey: ObjectIdentifier(client)) != nil else { return }
        guard client.authenticated else { return }
        // A phone can vanish mid-press (screen lock, Wi‑Fi drop, reload). Never leave a button
        // held on the Mac: a stuck synthetic mouse-down makes the real trackpad need two clicks.
        sink.handle(.button(button: .left, down: false))
        sink.handle(.button(button: .right, down: false))
        sink.handle(.laser(on: false))
        notifyCount()
    }

    fileprivate func notifyCount() {
        let n = clients.values.filter(\.authenticated).count
        onClientsChanged?(n)
    }

    fileprivate func handleText(_ text: String, from client: Client) {
        guard let msg = ControlMessage.parse(text) else { return }
        if case .auth(let code) = msg {
            let result = pairing.verify(code)
            client.send(text: #"{"t":"auth","ok":\#(result == .ok),"locked":\#(result == .locked)}"#)
            if result == .ok {
                if !client.authenticated { client.authenticated = true; notifyCount() }
                client.send(text: theme)
                client.send(text: prefs)
            } else {
                client.wrongAttempts += 1
                if client.wrongAttempts >= Self.maxWrongPerConnection { client.close() }
            }
            return
        }
        guard client.authenticated else { return }
        sink.handle(msg)
    }

    fileprivate func handleHTTP(_ req: HTTPRequest, from client: Client) {
        if req.path == "/ws", req.headers["upgrade"]?.lowercased() == "websocket",
           let key = req.headers["sec-websocket-key"] {
            client.conn.send(content: websocketUpgradeResponse(key: key), completion: .idempotent)
            client.isWebSocket = true
            return
        }
        let response = req.path == "/"
            ? httpResponse(status: 200, contentType: "text/html; charset=utf-8", body: Data(WebPage.html.utf8))
            : httpResponse(status: 404, contentType: "text/plain", body: Data("Not found".utf8))
        client.conn.send(content: response, completion: .contentProcessed { [weak client] _ in client?.close() })
    }
}

private final class Box<T>: @unchecked Sendable {
    var value: T
    init(_ v: T) { value = v }
}

/// One TCP connection; starts as HTTP and may upgrade to WebSocket.
private final class Client: @unchecked Sendable {
    let conn: NWConnection
    unowned let server: ControlServer
    var isWebSocket = false
    var authenticated = false
    var wrongAttempts = 0
    private var httpBuffer = Data()
    private var decoder = WebSocketDecoder()

    init(conn: NWConnection, server: ControlServer) {
        self.conn = conn
        self.server = server
    }

    func receive() {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, done, error in
            guard let self else { return }
            if let data, !data.isEmpty { self.process(data) }
            if done || error != nil { self.close(); return }
            if self.conn.state != .cancelled { self.receive() }
        }
    }

    private func process(_ data: Data) {
        if !isWebSocket {
            httpBuffer.append(data)
            if httpBuffer.count > HTTPRequest.maxHeadSize { close(); return }
            guard let (req, used) = HTTPRequest.parse(httpBuffer) else { return }
            let rest = httpBuffer.dropFirst(used)
            httpBuffer = Data()
            server.handleHTTP(req, from: self)
            if isWebSocket, !rest.isEmpty { process(Data(rest)) }
            return
        }
        do {
            for frame in try decoder.append(data) {
                switch frame {
                case .text(let t): server.handleText(t, from: self)
                case .ping(let p): conn.send(content: encodePong(p), completion: .idempotent)
                case .close: close()
                }
            }
        } catch {
            close()
        }
    }

    func send(text: String) {
        conn.send(content: encodeWSFrame(text: text), completion: .idempotent)
    }

    func close() {
        guard conn.state != .cancelled else { return }
        if isWebSocket {
            conn.send(content: encodeClose(), completion: .contentProcessed { [conn] _ in conn.cancel() })
        } else {
            conn.cancel()
        }
        server.remove(self)
    }
}
