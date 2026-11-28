import Testing
@testable import EZControlCore

@Test func pageHasAllScreens() {
    for id in [#"id="pair""#, #"id="trackpad""#, #"id="slides""#, #"id="code""#] {
        #expect(WebPage.html.contains(id), "missing \(id)")
    }
}

@Test func pageConnectsToWebSocketEndpoint() {
    #expect(WebPage.html.contains("/ws"))
    #expect(WebPage.html.contains("inputmode=\"numeric\""))
}

@Test func pageDisablesZoom() {
    #expect(WebPage.html.contains("user-scalable=no"))
}
