import AppKit
import WebKit

/// A normal window on Verse, for signing in and changing its settings. The
/// overlay shares its storage. Closing it frees the web view.
@MainActor
final class SignInWindow: NSObject, NSWindowDelegate, WKUIDelegate {
    private var window: NSWindow?

    func open() {
        if window == nil {
            let frame = NSRect(x: 0, y: 0, width: 1000, height: 700)
            let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
            window.title = "Verse"
            window.isReleasedWhenClosed = false
            window.delegate = self
            let webView = makeVerseWebView(frame: frame)
            webView.uiDelegate = self
            webView.load(URLRequest(url: Settings.signInURL))
            window.contentView = webView
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window?.contentView = nil
        window = nil
    }

    /// Links that want a new window open in the browser.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url, url.scheme == "https" { NSWorkspace.shared.open(url) }
        return nil
    }
}
