import WebKit

@MainActor
func makeVerseWebView(frame: NSRect) -> WKWebView {
    let store = WKWebsiteDataStore.default()
    // WebKit deletes a site's local storage after 7 days without a click or key
    // press on it. The overlay never gets any, so Verse's Spotify login would
    // keep disappearing. Only Verse and Spotify's login are ever opened here.
    setPrivateFlag(store, "_setResourceLoadStatisticsEnabled:", false)

    let config = WKWebViewConfiguration()
    config.websiteDataStore = store
    return WKWebView(frame: frame, configuration: config)
}

/// Calls a private `-setX:(BOOL)` if this version of WebKit still has it.
@MainActor
func setPrivateFlag(_ object: NSObject, _ name: String, _ value: Bool) {
    let selector = NSSelectorFromString(name)
    guard object.responds(to: selector), let method = object.method(for: selector) else {
        log.notice("WebKit has no \(name, privacy: .public)")
        return
    }
    typealias Setter = @convention(c) (NSObject, Selector, Bool) -> Void
    unsafeBitCast(method, to: Setter.self)(object, selector, value)
}
