import Foundation
import VerseLockCore

/// User defaults, e.g. `defaults write tw.nath.verse-lock batterySeconds 0`.
enum Settings {
    private static let defaults = UserDefaults.standard
    /// `lock` keeps Verse idle, without controls, and deaf to input. `still` stops
    /// the background moving, which is most of the GPU work.
    private static let defaultURL = "https://verse.nath.tw/?lock&still"

    static func registerDefaults() {
        defaults.register(defaults: [
            "enabled": true,
            "url": defaultURL,
            "idleSeconds": 5.0,
            "pluggedInSeconds": 600.0,
            "batterySeconds": 60.0,
        ])
    }

    static var enabled: Bool {
        get { defaults.bool(forKey: "enabled") }
        set { defaults.set(newValue, forKey: "enabled") }
    }

    /// The page shown on the lock screen, with Verse's display parameters.
    static var url: URL {
        guard let url = defaults.string(forKey: "url").flatMap(URL.init(string:)), url.scheme == "https" else {
            return URL(string: defaultURL)!
        }
        return url
    }

    /// The same Verse without parameters: signing in needs its controls.
    static var signInURL: URL {
        var parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        parts.query = nil
        parts.fragment = nil
        return parts.url!
    }

    static var limits: Limits {
        Limits(
            idleDelay: max(1, defaults.double(forKey: "idleSeconds")),
            pluggedIn: defaults.double(forKey: "pluggedInSeconds"),
            battery: defaults.double(forKey: "batterySeconds")
        )
    }
}
