import AppKit
import IOKit.ps
import VerseLockCore

/// Keeps `conditions` up to date from system notifications. Never polls.
@MainActor
final class Monitor {
    private(set) var conditions = Conditions() {
        didSet { if conditions != oldValue { onChange?() } }
    }
    var onChange: (() -> Void)?
    /// The display came back on, which takes a key press, a click or the lid.
    var onWake: (() -> Void)?

    private static let spotify = "com.spotify.client"

    func start() {
        conditions.enabled = Settings.enabled
        conditions.locked = Self.isLocked()
        conditions.displayAwake = CGDisplayIsAsleep(CGMainDisplayID()) == 0
        conditions.playing = Self.askSpotify()
        updatePower()

        let distributed = DistributedNotificationCenter.default()
        observe(distributed, "com.apple.screenIsLocked") { $0.conditions.locked = true }
        observe(distributed, "com.apple.screenIsUnlocked") { $0.conditions.locked = false }
        distributed.addObserver(self, selector: #selector(playbackChanged), name: .init("com.spotify.client.PlaybackStateChanged"),
                                object: nil, suspensionBehavior: .deliverImmediately)

        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.screensDidSleepNotification.rawValue) { $0.conditions.displayAwake = false }
        observe(workspace, NSWorkspace.screensDidWakeNotification.rawValue) {
            $0.onWake?()
            $0.conditions.displayAwake = true
        }
        workspace.addObserver(self, selector: #selector(appQuit), name: NSWorkspace.didTerminateApplicationNotification, object: nil)

        observe(.default, Notification.Name.NSProcessInfoPowerStateDidChange.rawValue) { $0.updatePower() }
        observe(.default, ProcessInfo.thermalStateDidChangeNotification.rawValue) { $0.updatePower() }
        // The "limited" source fires only on plugging in or out, not on every percent.
        let context = Unmanaged.passUnretained(self).toOpaque()
        let source = IOPSCreateLimitedPowerNotification({ context in
            guard let context else { return }
            let monitor = Unmanaged<Monitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.updatePower() }
        }, context)?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
    }

    func setEnabled(_ enabled: Bool) {
        Settings.enabled = enabled
        conditions.enabled = enabled
    }

    private func observe(_ center: NotificationCenter, _ name: String, _ action: @escaping @MainActor (Monitor) -> Void) {
        center.addObserver(forName: .init(name), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
    }

    @objc private func playbackChanged(_ note: Notification) {
        conditions.playing = note.userInfo?["Player State"] as? String == "Playing"
    }

    @objc private func appQuit(_ note: Notification) {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if app?.bundleIdentifier == Self.spotify { conditions.playing = false }
    }

    private func updatePower() {
        var c = conditions
        let type = IOPSGetProvidingPowerSourceType(IOPSCopyPowerSourcesInfo()?.takeRetainedValue())?.takeUnretainedValue()
        c.onBattery = type as String? == kIOPSBatteryPowerValue
        c.lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        c.hot = [.serious, .critical].contains(ProcessInfo.processInfo.thermalState)
        conditions = c
    }

    private static func isLocked() -> Bool {
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        return session?["CGSSessionScreenIsLocked"] as? Bool ?? false
    }

    /// Spotify announces only changes, so a song already playing at launch has to
    /// be asked for, once. macOS asks the user to allow it the first time.
    private static func askSpotify() -> Bool {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: spotify).isEmpty else { return false }
        let script = NSAppleScript(source: "tell application id \"\(spotify)\" to return player state is playing")
        var error: NSDictionary?
        let result = script?.executeAndReturnError(&error)
        if let error { log.notice("Spotify didn't answer: \(error, privacy: .public)") }
        return result?.booleanValue ?? false
    }
}
