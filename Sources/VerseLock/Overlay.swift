import AppKit
import WebKit

/// Verse, full screen above the lock screen. The web view exists only from
/// `show` until the end of `hide`, so nothing of it runs at other times.
@MainActor
final class Overlay: NSObject, WKNavigationDelegate {
    private static let loadTimeout: TimeInterval = 15

    /// The page couldn't be shown: offline, crashed, or not signed in.
    var onFailure: ((String) -> Void)?
    var onShown: (() -> Void)?

    private var window: NSWindow?
    private var webView: WKWebView?
    private var titleObservation: NSKeyValueObservation?
    private var timeout: Timer?
    private var lockScreen: LockScreenSpace?
    private var fade: TimeInterval = 0

    var isActive: Bool { window != nil }

    /// Loads Verse unseen, then fades it in once it has a song on screen.
    func show(_ url: URL, fade: TimeInterval, aboveLockScreen: Bool) {
        guard window == nil else { return }
        self.fade = fade
        guard let screen = NSScreen.screens.first else { return fail("no display") }
        if aboveLockScreen, lockScreen == nil {
            lockScreen = LockScreenSpace()
            if lockScreen == nil { return fail("SkyLight is unavailable on this macOS version") }
        }

        let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.backgroundColor = .black
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.animationBehavior = .none
        window.alphaValue = 0

        let webView = makeVerseWebView(frame: NSRect(origin: .zero, size: screen.frame.size))
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        // WebKit may take a window above the lock screen for a covered one and
        // stop drawing. This one is only ever open while it should be seen.
        setPrivateFlag(webView, "_setWindowOcclusionDetectionEnabled:", false)
        window.contentView = webView
        window.setFrame(screen.frame, display: false)
        window.orderFrontRegardless()
        if aboveLockScreen { lockScreen?.add(window) }

        self.window = window
        self.webView = webView

        // Verse titles the page "Song · Artist" once it knows what's playing. It
        // stays "Verse" while connecting and on the login screen.
        titleObservation = webView.observe(\.title) { [weak self] view, _ in
            MainActor.assumeIsolated {
                guard let title = view.title, !title.isEmpty, title != "Verse" else { return }
                self?.reveal()
            }
        }
        timeout = Timer.scheduledTimer(withTimeInterval: Self.loadTimeout, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.fail("no song after \(Int(Self.loadTimeout)) s; is Verse signed in?") }
        }
        webView.load(URLRequest(url: url))
    }

    func hide(animated: Bool = true) {
        Cursor.show()
        timeout?.invalidate()
        timeout = nil
        titleObservation = nil
        guard let window, let webView else { return }
        self.window = nil
        self.webView = nil
        webView.navigationDelegate = nil

        let close: @MainActor @Sendable () -> Void = {
            webView.stopLoading()
            window.contentView = nil
            window.close()
        }
        guard animated, window.alphaValue > 0 else { return close() }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.25
            window.animator().alphaValue = 0
        }, completionHandler: { MainActor.assumeIsolated(close) })
    }

    private func reveal() {
        guard let window, titleObservation != nil else { return }
        titleObservation = nil
        timeout?.invalidate()
        timeout = nil
        Cursor.hide()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = fade
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            window.animator().alphaValue = 1
        }
        onShown?()
    }

    private func fail(_ reason: String) {
        hide()
        onFailure?(reason)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        fail(error.localizedDescription)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        fail(error.localizedDescription)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        fail("the page crashed")
    }
}
