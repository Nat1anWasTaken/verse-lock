import Foundation

/// Everything that decides whether Verse may be on the lock screen.
public struct Conditions: Equatable {
    public var enabled = true
    public var locked = false
    public var playing = false
    public var displayAwake = true
    public var onBattery = false
    public var lowPowerMode = false
    public var hot = false

    public init() {}
}

public struct Limits: Equatable {
    /// Seconds without input before Verse fades in.
    public var idleDelay: TimeInterval
    /// Longest time on screen, in seconds. 0 means never show.
    public var pluggedIn: TimeInterval
    public var battery: TimeInterval

    public init(idleDelay: TimeInterval = 5, pluggedIn: TimeInterval = 600, battery: TimeInterval = 60) {
        self.idleDelay = idleDelay
        self.pluggedIn = pluggedIn
        self.battery = battery
    }
}

public enum Policy {
    /// How long Verse may stay up under these conditions, or nil if it may not show.
    public static func budget(_ c: Conditions, _ limits: Limits) -> TimeInterval? {
        guard c.enabled, c.locked, c.playing, c.displayAwake, !c.lowPowerMode, !c.hot else { return nil }
        let budget = c.onBattery ? limits.battery : limits.pluggedIn
        return budget > 0 ? budget : nil
    }

    /// Time until the user counts as idle, or nil if they already do.
    public static func wait(idleFor idle: TimeInterval, _ limits: Limits) -> TimeInterval? {
        // Never sooner than 0.1 s, so rounding can't turn the timer into a spin.
        idle >= limits.idleDelay ? nil : max(0.1, limits.idleDelay - idle)
    }
}
