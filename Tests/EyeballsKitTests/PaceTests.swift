import CoreGraphics
import Foundation
import Testing
@testable import EyeballsKit

/// Ticks a pace at whatever rate it asks for, as the app does.
private struct Clock {
    var pace = Pace()
    var now: TimeInterval = 100
    /// Movement not yet drawn, as in the view, which skips steps under 0.05 points.
    var pending: CGFloat = 0
    var ticks = 0

    init() { pace.wake(now: now) }

    /// Runs for `seconds` with the pupils moving `speed` points a second.
    mutating func run(_ seconds: TimeInterval, speed: CGFloat = 0, animating: Bool = false, asleep: Bool = false) {
        let end = now + seconds
        ticks = 0
        while now < end {
            now += pace.rate.interval
            pending += speed * CGFloat(pace.rate.interval)
            var step: CGFloat?
            if pending > 0.05 {
                step = pending
                pending = 0
            }
            pace.note(step: step, animating: animating, asleep: asleep, now: now)
            ticks += 1
        }
    }
}

@Test func aFastPupilRunsAtTheFullRate() {
    var clock = Clock()
    clock.run(2, speed: 20)
    #expect(clock.pace.rate == .full)
}

@Test func aDriftingPupilRunsAtHalfTheRateWithoutFlapping() {
    var clock = Clock()
    for speed: CGFloat in [0.3, 1, 2, 2.9] {
        clock.run(1, speed: speed)
        clock.run(4, speed: speed)
        #expect(clock.pace.rate == .easy)
        #expect(clock.ticks <= 122)
    }
}

@Test func aStillPupilRestsAndMovementBringsTheFullRateBackAtOnce() {
    var clock = Clock()
    clock.run(1)
    #expect(clock.pace.rate == .easy)
    clock.run(1.5)
    #expect(clock.pace.rate == .rest)
    clock.run(0.13, speed: 20)
    #expect(clock.pace.rate == .full)
}

@Test func animationsAlwaysRunAtTheFullRate() {
    var clock = Clock()
    clock.run(20, asleep: true)
    #expect(clock.pace.rate == .doze)
    clock.run(0.6, animating: true)
    #expect(clock.pace.rate == .full)
    clock.run(5, animating: true)
    #expect(clock.pace.rate == .full)
}

@Test func onlySleepingEyesDozeAndAGestureWakesThem() {
    var clock = Clock()
    clock.run(60)
    #expect(clock.pace.rate == .rest)
    clock.run(15, asleep: true)
    #expect(clock.pace.rate == .doze)
    clock.pace.wake(now: clock.now)
    #expect(clock.pace.rate == .full)
}
