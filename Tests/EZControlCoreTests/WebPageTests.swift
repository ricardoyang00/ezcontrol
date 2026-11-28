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

@Test func laserDotIsClassicRedByDefault() {
    #expect(WebPage.html.contains("--laser: #ff3b30; --laser-rgb: 255, 59, 48;"))
    #expect(WebPage.html.contains("background: radial-gradient(circle, var(--white) 0 22%, var(--laser) 45%"))
}

@Test func laserColorComesFromTheMac() {
    let html = WebPage.html
    #expect(html.contains("applyTheme(m.ui, m.logo, m.laser)"))
    #expect(html.contains("root.style.setProperty('--laser', laser)"))
    #expect(!html.contains("rgba(255,59,48"), "laser glow should follow the chosen color")
}

@Test func pageSupportsSystemLightAndDarkThemes() {
    let html = WebPage.html
    #expect(html.contains(":root[data-theme=\"dark\"]"))
    #expect(html.contains("@media (prefers-color-scheme: dark) { :root:not([data-theme=\"light\"])"))
    #expect(html.contains(":root[data-logo=\"dark\"]"))
    #expect(html.contains("@media (prefers-color-scheme: dark) { :root:not([data-logo=\"light\"])"))
    #expect(html.contains("m.t === 'theme'"))
    #expect(!html.contains("\\#("), "unexpanded Swift interpolation")
}

@Test func pageRecognizesMacTrackpadGestures() {
    let html = WebPage.html
    #expect(html.contains("m.t === 'prefs'"))
    for message in ["t: 'zoom'", "t: 'rotate'", "t: 'smartzoom'", "t: 'lookup'", "t: 'swipe'", "t: 'touch'", "p: 'end'"] {
        #expect(html.contains(message), "missing \(message)")
    }
    #expect(html.contains("prefs.drag3"))
    #expect(html.contains("prefs.dragLock"))
}
