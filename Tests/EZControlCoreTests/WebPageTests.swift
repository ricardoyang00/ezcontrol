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

@Test func slidesHasLaserNextPrevExitButNoBlackScreen() {
    #expect(WebPage.html.contains(#"id="laser""#))
    #expect(WebPage.html.contains(#"data-key="next""#))
    #expect(WebPage.html.contains(#"data-key="prev""#))
    #expect(WebPage.html.contains(#"data-key="escape""#))
    #expect(!WebPage.html.contains(#"data-key="black""#))
    #expect(!WebPage.html.contains("Black screen"))
}

@Test func pageReleasesHeldButtonsWhenHidden() {
    #expect(WebPage.html.contains("function releaseAll()"))
    #expect(WebPage.html.contains("addEventListener('visibilitychange', () => { if (document.hidden) releaseAll(); })"))
    #expect(WebPage.html.contains("addEventListener('pagehide', releaseAll)"))
}
