import CoreGraphics
import Testing
@testable import EZControlCore

@Test func formatsCodeInTwoGroups() {
    #expect(formatCode("482913") == "482 913")
    #expect(formatCode("12") == "12")
}

@Test func prefersEn0WiFiAddress() {
    let c: [(interface: String, address: String)] = [
        ("lo0", "127.0.0.1"), ("utun3", "10.8.0.2"), ("en1", "192.168.1.20"), ("en0", "192.168.1.10"),
    ]
    #expect(preferredLANAddress(c) == "192.168.1.10")
}

@Test func fallsBackToOtherEthernetAndSkipsLinkLocal() {
    let c: [(interface: String, address: String)] = [("en0", "169.254.3.4"), ("en5", "10.0.0.7"), ("bridge0", "192.168.2.1")]
    #expect(preferredLANAddress(c) == "10.0.0.7")
}

@Test func noLANAddressReturnsNil() {
    #expect(preferredLANAddress([("lo0", "127.0.0.1")]) == nil)
}

@Test func controllerURLUsesPort() {
    #expect(controllerURL(host: "192.168.1.10", port: 8765) == "http://192.168.1.10:8765")
}

@Test func logoGlyphFitsIn24UnitBox() {
    let box = CGRect(x: 0, y: 0, width: 24, height: 24)
    #expect(box.contains(LogoGlyph.arrow.boundingBoxOfPath))
    #expect(box.contains(LogoGlyph.waves(lineWidth: 2).boundingBoxOfPath))
}
