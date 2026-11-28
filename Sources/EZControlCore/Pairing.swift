import Foundation

public enum PairingResult: Equatable, Sendable {
    case ok, wrong, locked
}

/// Holds the 6-digit code for one "enabled" session and rate-limits guesses.
public final class PairingSession: @unchecked Sendable {
    public static let maxFailures = 10
    public static let lockDuration: TimeInterval = 60

    public let code: String
    private let now: () -> Date
    private let lock = NSLock()
    private var failures = 0
    private var lockedUntil: Date?

    public init(code: String? = nil, now: @escaping () -> Date = Date.init) {
        self.code = code ?? Self.randomCode()
        self.now = now
    }

    public static func randomCode() -> String {
        String(format: "%06d", Int.random(in: 0..<1_000_000))
    }

    public func verify(_ attempt: String) -> PairingResult {
        lock.lock(); defer { lock.unlock() }
        if let until = lockedUntil {
            if now() < until { return .locked }
            lockedUntil = nil
            failures = 0
        }
        if attempt.trimmingCharacters(in: .whitespaces) == code { return .ok }
        failures += 1
        if failures >= Self.maxFailures {
            lockedUntil = now().addingTimeInterval(Self.lockDuration)
            return .locked
        }
        return .wrong
    }
}
