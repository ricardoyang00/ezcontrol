import Testing
@testable import EZControlCore

@Test func paletteMatchesBrandColors() {
    #expect(Palette.white.hex == "#ffffff")
    #expect(Palette.periwinkle.hex == "#7e89e6")
    #expect(Palette.royal.hex == "#2537d5")
    #expect(Palette.black.hex == "#000000")
}

@Test func paletteComponentsAreUnitFloats() {
    let c = Palette.royal
    #expect(abs(c.red - 0x25 / 255.0) < 1e-9)
    #expect(abs(c.green - 0x37 / 255.0) < 1e-9)
    #expect(abs(c.blue - 0xd5 / 255.0) < 1e-9)
}

@Test func webPageUsesOnlyBrandAccentColors() {
    for c in [Palette.white, Palette.periwinkle, Palette.royal, Palette.black] {
        #expect(WebPage.html.lowercased().contains(c.hex), "missing \(c.hex)")
    }
    // Old dark-theme colors are gone.
    #expect(!WebPage.html.contains("#0b0d12"))
    #expect(!WebPage.html.contains("#6a5cff"))
}
