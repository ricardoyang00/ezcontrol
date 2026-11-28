import Foundation

/// "482913" → "482 913" for easy reading off the screen.
public func formatCode(_ code: String) -> String {
    guard code.count == 6 else { return code }
    return "\(code.prefix(3)) \(code.suffix(3))"
}

/// Picks the address a phone on the same Wi‑Fi can reach: en0 first, then other en*,
/// skipping loopback and link-local (169.254.x.x) addresses.
public func preferredLANAddress(_ candidates: [(interface: String, address: String)]) -> String? {
    let usable = candidates.filter {
        $0.interface.hasPrefix("en") && !$0.address.hasPrefix("127.") && !$0.address.hasPrefix("169.254.")
    }
    return (usable.first { $0.interface == "en0" } ?? usable.sorted { $0.interface < $1.interface }.first)?.address
}

public func controllerURL(host: String, port: UInt16) -> String { "http://\(host):\(port)" }

/// All IPv4 addresses of this Mac's interfaces.
public func localIPv4Addresses() -> [(interface: String, address: String)] {
    var result: [(String, String)] = []
    var head: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&head) == 0, let first = head else { return [] }
    defer { freeifaddrs(head) }
    for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
        guard let sa = ptr.pointee.ifa_addr, sa.pointee.sa_family == UInt8(AF_INET) else { continue }
        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        guard getnameinfo(sa, socklen_t(sa.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0
        else { continue }
        result.append((String(cString: ptr.pointee.ifa_name), String(decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)))
    }
    return result
}
