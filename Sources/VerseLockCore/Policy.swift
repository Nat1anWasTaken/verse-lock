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
    /// Longest time on screen, in seconds. 0 means no limit.
    public var pluggedIn: TimeInterval
    public var battery: TimeInterval
    public var onBattery: Bool
    public var inLowPowerMode: Bool

    public init(idleDelay: TimeInterval = 5, pluggedIn: TimeInterval = 600, battery: TimeInterval = 60, onBattery: Bool = true, inLowPowerMode: Bool = false) {
        self.idleDelay = idleDelay
        self.pluggedIn = pluggedIn
        self.battery = battery
        self.onBattery = onBattery
        self.inLowPowerMode = inLowPowerMode
    }
}

public enum Policy {
    /// How long Verse may stay up under these conditions, or nil if it may not show.
    /// Infinite when there is no limit.
    public static func budget(_ c: Conditions, _ limits: Limits) -> TimeInterval? {
        guard c.enabled, c.locked, c.playing, c.displayAwake, !c.hot,
              limits.onBattery || !c.onBattery,
              limits.inLowPowerMode || !c.lowPowerMode
        else { return nil }
        let budget = c.onBattery ? limits.battery : limits.pluggedIn
        return budget > 0 ? budget : .infinity
    }

    /// Time until the user counts as idle, or nil if they already do.
    public static func wait(idleFor idle: TimeInterval, _ limits: Limits) -> TimeInterval? {
        // Never sooner than 0.1 s, so rounding can't turn the timer into a spin.
        idle >= limits.idleDelay ? nil : max(0.1, limits.idleDelay - idle)
    }
}
