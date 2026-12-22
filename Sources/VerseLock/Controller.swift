import AppKit
import IOKit.pwr_mgt
import VerseLockCore

/// Decides when the overlay comes and goes.
///
/// Unlocked, or with nothing playing, no timer runs at all. Locked and playing,
/// one timer waits out the idle delay. Only while Verse is up is input checked
/// for repeatedly: the lock screen hides events from other apps, so the time
/// since the last one has to be read.
@MainActor
final class Controller {
    private static let inputCheck: TimeInterval = 0.25

    let monitor = Monitor()
    private let overlay = Overlay()
    private var timer: Timer?
    private var hideAt: Date?
    private var shownAt = Date.distantPast
    private var displayAssertion = IOPMAssertionID(0)
    private var activity: NSObjectProtocol?
    private var previewing = false
    /// Verse had its time, failed to load, or was dismissed for good. Nothing more until the display has
    /// slept and woken, or the Mac is unlocked and locked again.
    private var done = false

    func start() {
        monitor.onChange = { [weak self] in self?.update() }
        monitor.onWake = { [weak self] in self?.done = false }
        overlay.onShown = { [weak self] in self?.shown() }
        overlay.onFailure = { [weak self] reason in
            log.error("Can't show Verse: \(reason, privacy: .public)")
            self?.finish()
        }
        monitor.start()
        update()
    }

    /// Shows the overlay on the unlocked desktop until the next input.
    func preview() {
        guard !overlay.isActive, !monitor.conditions.locked else { return }
        previewing = true
        open(for: 60, aboveLockScreen: false)
    }

    private var budget: TimeInterval? {
        previewing ? 60 : Policy.budget(monitor.conditions, Settings.limits)
    }

    private func update() {
        if !monitor.conditions.locked { done = false }
        if monitor.conditions.locked, previewing { close() } // a preview isn't above the lock screen
        guard let budget else { return stop() }
        if overlay.isActive {
            // Unplugging while Verse is up shortens what's left.
            hideAt = min(hideAt ?? .distantFuture, shownAt.addingTimeInterval(budget))
        } else if !done {
            waitForIdle()
        }
    }

    private func waitForIdle() {
        guard let budget, !done, !overlay.isActive else { return }
        // Keeps App Nap from stretching the timers. System sleep stays allowed.
        activity = activity ?? ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Waiting to show Verse")
        // The lock screen turns the display off after 5 s without input unless
        // something already holds it on, so waiting until Verse opens is too late.
        // Renewed on every input, and never for longer than this wait needs.
        holdDisplay(for: Settings.limits.idleDelay + 5)
        guard let wait = Policy.wait(idleFor: idleTime(), Settings.limits) else {
            return open(for: budget, aboveLockScreen: true)
        }
        schedule(after: wait, tolerance: 0.3) { $0.waitForIdle() }
    }

    private func open(for budget: TimeInterval, aboveLockScreen: Bool) {
        shownAt = Date()
        hideAt = shownAt.addingTimeInterval(budget)
        holdDisplay(for: budget + 5)
        log.info("Opening Verse")
        overlay.show(Settings.url(onBattery: monitor.conditions.onBattery), fade: Settings.fade, aboveLockScreen: aboveLockScreen)
        if overlay.isActive { watchForInput() }
    }

    /// Has its own timeout, so a bug here can't keep the display lit, unless the
    /// user chose no limit.
    private func holdDisplay(for seconds: TimeInterval) {
        let previous = displayAssertion
        displayAssertion = 0
        IOPMAssertionCreateWithDescription(
            kIOPMAssertPreventUserIdleDisplaySleep as CFString, "Verse on the lock screen" as CFString, nil, nil, nil,
            seconds.isFinite ? seconds : 0, kIOPMAssertionTimeoutActionRelease as CFString, &displayAssertion)
        // Released after taking the new one, so there is no gap between them.
        if previous != 0 { IOPMAssertionRelease(previous) }
    }

    private func shown() {
        log.info("Verse is on screen")
    }

    private func watchForInput() {
        schedule(after: Self.inputCheck, tolerance: 0.05) { controller in
            // Any input since the overlay opened, except the click that opened a preview.
            let slack = controller.previewing ? 0.5 : 0
            if controller.idleTime() < Date().timeIntervalSince(controller.shownAt) - slack {
                log.info("Closing Verse: input")
                guard Settings.returnAfterInput || controller.previewing else { return controller.finish() }
                controller.close()
                controller.update()
            } else if Date() >= controller.hideAt ?? .distantPast {
                log.info("Closing Verse: time is up")
                controller.finish()
            } else {
                controller.watchForInput()
            }
        }
    }

    private func finish() {
        done = !previewing
        stop()
    }

    private func stop() {
        close()
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
    }

    private func close() {
        timer?.invalidate()
        timer = nil
        previewing = false
        hideAt = nil
        if displayAssertion != 0 { IOPMAssertionRelease(displayAssertion) }
        displayAssertion = 0
        overlay.hide(animated: monitor.conditions.displayAwake)
    }

    private func schedule(after delay: TimeInterval, tolerance: TimeInterval, _ action: @escaping @MainActor (Controller) -> Void) {
        timer?.invalidate()
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
        timer.tolerance = tolerance
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func idleTime() -> TimeInterval {
        CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: CGEventType(rawValue: ~0)!)
    }
}
