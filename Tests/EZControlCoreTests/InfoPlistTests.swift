import Foundation
import Testing

/// Resources/Info.plist, located relative to this test file.
func appInfoPlist() throws -> [String: Any] {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources/Info.plist")
    let data = try Data(contentsOf: url)
    return try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
}

@Test func infoPlistConfiguresSparkleFeedAndKey() throws {
    let plist = try appInfoPlist()
    #expect(plist["SUFeedURL"] as? String == "https://github.com/ricardoyang00/ezcontrol/releases/latest/download/appcast.xml")
    let key = try #require(plist["SUPublicEDKey"] as? String)
    #expect(Data(base64Encoded: key)?.count == 32, "Ed25519 public key is 32 bytes")
    #expect(plist["SUEnableAutomaticChecks"] as? Bool == true)
}
