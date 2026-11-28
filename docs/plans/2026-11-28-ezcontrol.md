# EZControl Implementation Plan

> **For agentic workers:** Implement this plan task-by-task, in order. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A macOS menu-bar app that serves a phone web UI on the LAN, paired by a 6-digit code, to control the Mac's mouse, clicks, scroll and slides.

**Architecture:** SwiftPM package. `EZControlCore` (library, pure + unit-tested): pairing/lockout, JSON control protocol, minimal HTTP + WebSocket codec, the TCP server on `Network.framework`, and the embedded web page. `EZControl` (executable): AppKit status item + popover, `CGEvent` injection, icon drawing. A shell script assembles an ad-hoc-signed `EZControl.app`.

**Tech Stack:** Swift 6.3, Network.framework, AppKit, CoreGraphics, CoreImage (QR), CryptoKit (WS handshake SHA‑1), swift-testing. Command Line Tools only (no Xcode).

**Spec:** `docs/specs/2026-11-28-ezcontrol-design.md`

## Global Constraints
- macOS 13+ (`platforms: [.macOS(.v13)]`), Swift 6 language mode, zero third-party dependencies.
- Port `8765`; code is 6 digits, regenerated per enable.
- Lockout: 5 wrong per connection → close; 10 wrong per session → locked 60 s.
- Bundle id `com.ezcontrol.app`, `LSUIElement = true`.
- Tests run via `scripts/test.sh` (adds CLT Testing.framework search/rpath flags).

## Review Focus
1. Phone sends input before auth → must be ignored (test in Task 2).
2. WebSocket frames split across TCP reads, or several frames in one read → decoder must buffer (test in Task 3).
3. Cursor moved past screen edges → clamped, never lost (test in Task 5, pure clamp function).
4. Disabling while phones are connected → all connections closed, port freed so re-enable works (test in Task 4).
5. Malformed / oversized JSON or frames → ignored or connection closed, never a crash (tests in Tasks 2 & 3).

---

### Task 1: Package scaffold + test runner

**Files:** Create `Package.swift`, `scripts/test.sh`, `.gitignore`, `Sources/EZControlCore/Version.swift`, `Sources/EZControl/main.swift` (stub), `Tests/EZControlCoreTests/SmokeTests.swift`

- [ ] `git init`; package with targets `EZControlCore`, `EZControl` (exec, depends on core), `EZControlCoreTests`.
- [ ] `scripts/test.sh` = `swift test` with `-F/-rpath` to `/Library/Developer/CommandLineTools/Library/Developer/Frameworks` and `-rpath …/Library/Developer/usr/lib`.
- [ ] Smoke test `#expect(EZControlCore.version == "1.0.0")` fails → implement → passes. Commit.

### Task 2: Pairing + protocol

**Files:** `Sources/EZControlCore/Pairing.swift`, `Sources/EZControlCore/ControlMessage.swift`, tests `PairingTests.swift`, `ControlMessageTests.swift`

**Produces:**
- `final class PairingSession` (`@unchecked Sendable`, lock-protected): `init(code: String? = nil, now: @escaping () -> Date = Date.init)`, `let code: String`, `func verify(_ attempt: String) -> PairingResult`; `enum PairingResult { case ok, wrong, locked }`. `static func randomCode() -> String` (6 digits, leading zeros allowed).
- `enum ControlMessage: Equatable { case auth(code: String); case move(dx: Double, dy: Double); case click(button: MouseButton, count: Int); case button(button: MouseButton, down: Bool); case scroll(dx: Double, dy: Double); case key(SlideKey) }`, `enum MouseButton: String { left, right }`, `enum SlideKey: String { next, prev, black, escape }`, `static func parse(_ text: String) -> ControlMessage?`.
- Wire format: `{"t":"auth","code":"123456"}`, `{"t":"move","dx":3,"dy":-1}`, `{"t":"click","b":"left","n":2}`, `{"t":"btn","b":"left","down":true}`, `{"t":"scroll","dx":0,"dy":-12}`, `{"t":"key","k":"next"}`.

Tests:
- `verifyCorrect` → `.ok`; `verifyWrong` → `.wrong`; after 10 wrongs → `.locked`, even for the right code; advancing injected clock 61 s → `.ok`.
- `randomCodeIsSixDigits` (1000 samples match `^[0-9]{6}$`).
- `parse` each wire example above to its case; `parse("garbage")`, `parse("{\"t\":\"move\"}")`, a 100 KB string, and `dx: NaN/huge` (clamp |d| ≤ 2000) → nil or clamped, never crash.

### Task 3: HTTP + WebSocket codec

**Files:** `Sources/EZControlCore/HTTP.swift`, `Sources/EZControlCore/WebSocketCodec.swift`, tests `HTTPTests.swift`, `WebSocketCodecTests.swift`

**Produces:**
- `struct HTTPRequest { method, path: String; headers: [String: String] /* lowercased keys */ }`, `static func parse(_ data: Data) -> HTTPRequest?` (returns nil until `\r\n\r\n` present; rejects > 16 KB head).
- `func websocketAccept(key: String) -> String` (SHA‑1 of key + `258EAFA5-E914-47DA-95CA-C5AB0DC85B11`, base64).
- `func httpResponse(status: Int, contentType: String, body: Data) -> Data`.
- `struct WebSocketDecoder { mutating func append(_ data: Data) throws -> [WSFrame] }`, `enum WSFrame: Equatable { case text(String), ping(Data), close }`; throws on unmasked client frame or payload > 64 KB. `func encodeWSFrame(text: String) -> Data`, `encodePong(_:)`, `encodeClose()`.

Tests: RFC 6455 example key `dGhlIHNhbXBsZSBub25jZQ==` → `s3pPLMBiTxaQ9kYGzzhZRbK+xOo=`; masked "Hello" frame decodes; same frame fed byte-by-byte yields one frame; two frames in one append yields two; unmasked frame throws; HTTP parse of a GET with `Upgrade: websocket` header.

### Task 4: Control server

**Files:** `Sources/EZControlCore/ControlServer.swift`, `Sources/EZControlCore/WebPage.swift`, test `ControlServerTests.swift`

**Consumes:** Tasks 2–3. **Produces:**
- `protocol InputSink: Sendable { func handle(_ message: ControlMessage) }`
- `final class ControlServer: @unchecked Sendable`: `init(port: UInt16 = 8765, pairing: PairingSession, sink: InputSink)`, `func start() throws`, `func stop()`, `var onClientsChanged: (@Sendable (Int) -> Void)?` (authenticated count).
- Routes: `GET /` → `WebPage.html`; `GET /ws` with upgrade → WebSocket; else 404. Per connection: until auth `.ok`, only `auth` messages processed; replies `{"t":"auth","ok":true|false,"locked":bool}`; 5 wrong → close.
- `enum WebPage { static let html: String }` — placeholder in this task, full UI in Task 6.

Tests (real loopback, using `URLSessionWebSocketTask` on an ephemeral port such as 18765): GET `/` returns 200 HTML; WS move before auth → sink gets nothing; auth wrong → `ok:false`; auth right then move → sink receives `.move`; `stop()` then `start()` on same port succeeds and old client is disconnected.

### Task 5: Mac input injection

**Files:** `Sources/EZControl/MouseController.swift`, `Sources/EZControlCore/CursorMath.swift`, test `CursorMathTests.swift`

**Produces:** `func clampPoint(_ p: CGPoint, to rects: [CGRect]) -> CGPoint` (nearest point inside union of displays); `func accelerate(_ d: Double, sensitivity: Double) -> Double` (`d * sensitivity * (1 + min(|d|, 40)/20)`). `final class MouseController: InputSink` posting `CGEvent`s: move (uses `.leftMouseDragged` while left held), clicks with `mouseEventClickState` = count, button down/up, scroll (`scrollWheelEvent2`, pixel units), keys (Right=124, Left=123, B=11, Esc=53). `static func ensureAccessibility(prompt: Bool) -> Bool`.

Tests: clamp inside unchanged; beyond right edge of single 1440×900 display → x = 1439; point in gap between two displays snaps to nearest; accelerate(0)=0, monotonic, sign-preserving.

### Task 6: Phone web UI

**Files:** Modify `Sources/EZControlCore/WebPage.swift` (single self-contained HTML/CSS/JS string); test addition in `ControlServerTests.swift`.

Implements spec "Phone UI" exactly: pairing screen, Trackpad/Slides tabs, gestures, sensitivity slider, auto-reconnect with backoff (1 s → 5 s), move events coalesced per `requestAnimationFrame`. Test: page contains `id="pair"`, `id="trackpad"`, `id="slides"` and connects to `/ws`. Manual check in Safari responsive mode.

### Task 7: Menu bar app, icon, bundle

**Files:** `Sources/EZControl/main.swift`, `AppDelegate.swift`, `StatusIcon.swift`, `PairingPopover.swift`, `NetworkInfo.swift`; `scripts/make-icon.swift`, `scripts/build-app.sh`, `Resources/Info.plist`, `README.md`

- `StatusIcon.image(active: Bool) -> NSImage` — 18 pt arrow + arcs; template when inactive, green (`systemGreen`) when active.
- Left-click toggles: enable → new `PairingSession`, `ControlServer.start()`, popover with code (`482 913` formatting), URL from `NetworkInfo.lanIPv4()` (first `en*` IPv4), QR via `CIQRCodeGenerator`, connected-device count, Accessibility warning if untrusted. Disable → `stop()`. Right/ctrl-click → menu (Show Pairing Info, Quit). Port-in-use error shown in popover.
- `scripts/make-icon.swift` draws 1024 px icon with CoreGraphics → iconset → `iconutil` → `Resources/AppIcon.icns`; also `docs/logo.png`.
- `scripts/build-app.sh`: `swift build -c release`, assemble `build/EZControl.app` (Info.plist, icns), `codesign --force -s -`.
- Verify: app launches, icon toggles color, phone/Safari on `http://<ip>:8765` pairs and moves the cursor. Commit.
