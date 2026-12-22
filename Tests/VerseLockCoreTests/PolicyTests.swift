import Testing
@testable import VerseLockCore

private func ready(_ change: (inout Conditions) -> Void = { _ in }) -> Conditions {
    var c = Conditions()
    c.locked = true
    c.playing = true
    change(&c)
    return c
}

@Test func showsOnlyWhileLockedAndPlaying() {
    #expect(Policy.budget(ready(), Limits()) == 600)
    #expect(Policy.budget(ready { $0.locked = false }, Limits()) == nil)
    #expect(Policy.budget(ready { $0.playing = false }, Limits()) == nil)
    #expect(Policy.budget(ready { $0.enabled = false }, Limits()) == nil)
}

@Test func savesPower() {
    #expect(Policy.budget(ready { $0.onBattery = true }, Limits()) == 60)
    #expect(Policy.budget(ready { $0.onBattery = true }, Limits(battery: 0)) == nil)
    #expect(Policy.budget(ready { $0.lowPowerMode = true }, Limits()) == nil)
    #expect(Policy.budget(ready { $0.hot = true }, Limits()) == nil)
    #expect(Policy.budget(ready { $0.displayAwake = false }, Limits()) == nil)
}

@Test func waitsForTheRestOfTheIdleDelay() {
    #expect(Policy.wait(idleFor: 0, Limits()) == 5)
    #expect(Policy.wait(idleFor: 3, Limits()) == 2)
    #expect(Policy.wait(idleFor: 4.9999, Limits()) == 0.1)
    #expect(Policy.wait(idleFor: 5, Limits()) == nil)
}
