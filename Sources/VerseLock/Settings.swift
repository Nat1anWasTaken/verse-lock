import Foundation
import VerseLockCore

/// User defaults, changed in the settings window or with `defaults write tw.nath.verse-lock`.
enum Settings {
    enum Background: String {
        case still, movingWhenPluggedIn, moving
    }

    private static let defaults = UserDefaults.standard
    /// `lock` keeps Verse idle, without controls, and deaf to input.
    static let defaultURL = "https://verse.nath.tw/?lock"

    private static let initial: [String: Any] = [
        "enabled": true,
        "idleSeconds": 5.0,
        "pluggedInSeconds": 600.0,
        "showOnBattery": true,
        "batterySeconds": 60.0,
        "background": Background.still.rawValue,
        "showInLowPowerMode": false,
        "returnAfterInput": true,
        "fadeSeconds": 1.2,
        "url": defaultURL,
    ]

    static func registerDefaults() { defaults.register(defaults: initial) }
    static func reset() { initial.keys.forEach(defaults.removeObject) }

    static var enabled: Bool {
        get { defaults.bool(forKey: "enabled") }
        set { defaults.set(newValue, forKey: "enabled") }
    }

    static var returnAfterInput: Bool { defaults.bool(forKey: "returnAfterInput") }
    static var fade: TimeInterval { min(10, max(0, defaults.double(forKey: "fadeSeconds"))) }

    static var limits: Limits {
        Limits(
            idleDelay: max(1, defaults.double(forKey: "idleSeconds")),
            pluggedIn: defaults.double(forKey: "pluggedInSeconds"),
            battery: defaults.double(forKey: "batterySeconds"),
            onBattery: defaults.bool(forKey: "showOnBattery"),
            inLowPowerMode: defaults.bool(forKey: "showInLowPowerMode")
        )
    }

    static func validURL(_ text: String) -> URL? {
        guard let url = URL(string: text), url.scheme == "https", url.host() != nil else { return nil }
        return url
    }

    private static var address: URLComponents {
        let url = defaults.string(forKey: "url").flatMap(validURL) ?? URL(string: defaultURL)!
        return URLComponents(url: url, resolvingAgainstBaseURL: false)!
    }

    /// The page for the lock screen. `still` stops Verse's background moving,
    /// which is most of its GPU work.
    static func url(onBattery: Bool) -> URL {
        let background = defaults.string(forKey: "background").flatMap(Background.init) ?? .still
        var parts = address
        if background == .still || (background == .movingWhenPluggedIn && onBattery) {
            parts.queryItems = (parts.queryItems ?? []).filter { $0.name != "still" } + [URLQueryItem(name: "still", value: nil)]
        }
        return parts.url!
    }

    /// The same Verse without parameters: signing in needs its controls.
    static var signInURL: URL {
        var parts = address
        parts.query = nil
        parts.fragment = nil
        return parts.url!
    }
}
