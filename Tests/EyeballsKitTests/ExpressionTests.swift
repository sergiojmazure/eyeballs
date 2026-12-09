import CoreGraphics
import Foundation
import Testing
@testable import EyeballsKit

/// Same numbers on every run.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Feeds a mood engine at 60 ticks a second.
private struct Session {
    var engine = MoodEngine()
    var now: TimeInterval = 100
    var pointer = CGPoint(x: 400, y: 300)
    let eyes = CGPoint(x: 1000, y: 900)
    var seen: Set<String> = []

    @discardableResult
    mutating func tick() -> Mood {
        now += 1.0 / 60
        let mood = engine.update(pointer: pointer, eyes: eyes, now: now)
        seen.insert("\(mood)")
        return mood
    }

    /// Glides the pointer to `target` over `seconds`.
    @discardableResult
    mutating func move(to target: CGPoint, over seconds: TimeInterval) -> Mood {
        let steps = max(1, Int(seconds * 60))
        let from = pointer
        var mood = Mood.calm
        for step in 1...steps {
            let t = CGFloat(step) / CGFloat(steps)
            pointer = CGPoint(x: from.x + (target.x - from.x) * t, y: from.y + (target.y - from.y) * t)
            mood = tick()
        }
        return mood
    }

    @discardableResult
    mutating func wait(_ seconds: TimeInterval) -> Mood {
        var mood = Mood.calm
        for _ in 0..<max(1, Int(seconds * 60)) { mood = tick() }
        return mood
    }

    /// Brings the pointer between the eyes and takes it away again.
    mutating func poke() -> Mood {
        move(to: eyes, over: 0.6)
        let mood = wait(0.1)
        move(to: CGPoint(x: eyes.x - 200, y: eyes.y - 200), over: 0.6)
        return mood
    }
}

@Test func slowMovementKeepsTheEyesCalm() {
    var session = Session()
    session.move(to: CGPoint(x: 900, y: 500), over: 2)
    session.move(to: CGPoint(x: 300, y: 200), over: 2)
    #expect(session.seen == ["calm"])
}

@Test func aFastSweepSurprisesThenWearsOff() {
    var session = Session()
    session.wait(1)
    #expect(session.move(to: CGPoint(x: 1600, y: 500), over: 0.2) == .surprised)
    #expect(session.wait(0.5) == .surprised)
    #expect(session.wait(1.5) == .calm)
}

@Test func surpriseDoesNotRepeatRightAway() {
    var session = Session()
    session.move(to: CGPoint(x: 1600, y: 500), over: 0.2)
    session.wait(3)
    #expect(session.move(to: CGPoint(x: 300, y: 500), over: 0.2) == .calm)
}

@Test func goingCrossEyedOnceIsFine() {
    var session = Session()
    #expect(session.poke() == .calm)
    #expect(!session.seen.contains("annoyed"))
}

@Test func goingCrossEyedTwiceAnnoysThenWearsOff() {
    var session = Session()
    _ = session.poke()
    #expect(session.poke() == .annoyed)
    #expect(session.wait(6) == .calm)
}

@Test func twoPokesFarApartDoNotAnnoy() {
    var session = Session()
    _ = session.poke()
    session.wait(15)
    #expect(session.poke() == .calm)
}

@Test func hoveringBetweenTheEyesCountsOnce() {
    var session = Session()
    session.move(to: session.eyes, over: 0.6)
    for _ in 0..<20 {
        session.move(to: CGPoint(x: session.eyes.x + 6, y: session.eyes.y), over: 0.1)
        session.move(to: CGPoint(x: session.eyes.x - 6, y: session.eyes.y), over: 0.1)
    }
    #expect(!session.seen.contains("annoyed"))
}

@Test func shakingThePointerMakesTheEyesSmug() {
    var session = Session()
    for _ in 0..<5 {
        session.move(to: CGPoint(x: 520, y: 300), over: 0.1)
        session.move(to: CGPoint(x: 400, y: 300), over: 0.1)
    }
    #expect(session.wait(0.1) == .smug)
    #expect(session.wait(5) == .calm)
}

@Test func aStillPointerMakesTheEyesDrowsyThenAsleepAndMovementWakesThem() {
    var session = Session()
    #expect(session.wait(30) == .calm)
    #expect(session.wait(31) == .drowsy)
    #expect(session.wait(120) == .asleep)
    #expect(session.move(to: CGPoint(x: 420, y: 310), over: 0.5) == .happy)
    #expect(session.wait(3) == .calm)
}

@Test func blinksComeEveryFewSecondsAndAreQuick() {
    var blinker = Blinker(generator: SeededGenerator(state: 7))
    var starts: [TimeInterval] = [], wasShut = false, reachedShut = false
    var began: TimeInterval?, longest: TimeInterval = 0
    for tick in 0..<(240 * 60) {
        let now = Double(tick) / 60
        let closure = blinker.closure(at: now)
        #expect(closure >= 0 && closure <= 1)
        if closure > 0.95 { reachedShut = true }
        if closure > 0, !wasShut { starts.append(now); began = now }
        if closure == 0, wasShut, let from = began { longest = max(longest, now - from) }
        wasShut = closure > 0
    }
    #expect(reachedShut)
    #expect(longest < 0.3)
    // Four minutes hold roughly 17 to 48 blinks at one every 5 to 14 seconds.
    #expect(starts.count >= 15 && starts.count <= 60)
    let gaps = zip(starts, starts.dropFirst()).map { $1 - $0 }
    #expect(gaps.allSatisfy { $0 <= 14.5 })
    // A gap is either a double blink or a normal pause, never in between.
    #expect(gaps.allSatisfy { $0 < 0.6 || $0 >= 5 })
}

@Test func posesEaseTowardTheirTarget() {
    var pose = EyePose.open
    let target = Mood.annoyed.poses.left
    for _ in 0..<60 { pose = pose.approaching(target, dt: 1.0 / 60) }
    #expect(pose == target)
    let halfway = EyePose.open.approaching(target, dt: 0.05)
    #expect(halfway.upperLid > 0 && halfway.upperLid < target.upperLid)
}

@Test func aFullBlinkShutsEveryPoseAndSleepIsShut() {
    for mood in Mood.allCases {
        #expect(mood.poses.blinking(1).left.isClosed && mood.poses.blinking(1).right.isClosed)
        #expect(mood.poses.blinking(0) == mood.poses)
    }
    #expect(Mood.asleep.poses.left.isClosed)
    #expect(!Mood.drowsy.poses.left.isClosed)
}

@Test func aWiderEyeStillHoldsItsPupil() {
    let geometry = EyeGeometry()
    let pose = Mood.surprised.poses.left
    #expect(geometry.travel(eyeScale: pose.eyeScale, pupilScale: pose.pupilScale) > geometry.travel)
}

@Test func aClickGetsAWinkWithOneEyeOnly() {
    var session = Session()
    session.wait(1)
    session.engine.wink(now: session.now)
    #expect(session.wait(0.2) == .winking)
    #expect(session.wait(1) == .calm)
    let poses = Mood.winking.poses
    #expect(poses.right.isClosed && !poses.left.isClosed)
}

@Test func goingRoundAndRoundMakesTheEyesDizzyNotSmug() {
    var session = Session()
    let center = CGPoint(x: 500, y: 400)
    session.move(to: CGPoint(x: center.x + 120, y: center.y), over: 0.3)
    // Three turns, one a second.
    for step in 1...180 {
        let angle = Double(step) / 60 * 2 * .pi
        session.pointer = CGPoint(x: center.x + cos(angle) * 120, y: center.y + sin(angle) * 120)
        session.tick()
    }
    #expect(session.seen.contains("dizzy"))
    #expect(!session.seen.contains("smug"))
    #expect(session.wait(4) == .calm)
}

@Test func shakingIsNotDizziness() {
    var session = Session()
    for _ in 0..<8 {
        session.move(to: CGPoint(x: 520, y: 300), over: 0.1)
        session.move(to: CGPoint(x: 400, y: 300), over: 0.1)
    }
    #expect(!session.seen.contains("dizzy"))
}

@Test func staringAtTheEyesMakesThemShy() {
    var session = Session()
    session.move(to: CGPoint(x: session.eyes.x + 5, y: session.eyes.y - 3), over: 1)
    #expect(session.wait(2) == .calm)
    #expect(session.wait(1.5) == .shy)
    #expect(Mood.shy.gaze == .away)
    session.move(to: CGPoint(x: 400, y: 300), over: 1)
    #expect(session.wait(5) == .calm)
}

@Test func creepingUpOnTheEyesMakesThemSkeptical() {
    var session = Session()
    session.pointer = CGPoint(x: session.eyes.x - 200, y: session.eyes.y - 60)
    session.wait(1)
    #expect(session.move(to: CGPoint(x: session.eyes.x - 60, y: session.eyes.y - 30), over: 2.5) == .skeptical)
    let poses = Mood.skeptical.poses
    #expect(poses.left.upperLid > poses.right.upperLid)
}

@Test func rushingAtTheEyesIsNotCreeping() {
    var session = Session()
    session.pointer = CGPoint(x: session.eyes.x - 300, y: session.eyes.y - 100)
    session.wait(1)
    session.move(to: CGPoint(x: session.eyes.x - 60, y: session.eyes.y - 30), over: 0.3)
    session.wait(2)
    #expect(!session.seen.contains("skeptical"))
}

@Test func dizzyPupilsStayInsideAndGoOppositeWays() {
    let travel = EyeGeometry().travel
    for step in 0..<60 {
        let elapsed = Double(step) / 60
        let left = Gaze.styledOffset(.spin, isLeft: true, elapsed: elapsed, travel: travel)
        let right = Gaze.styledOffset(.spin, isLeft: false, elapsed: elapsed, travel: travel)
        #expect((left.dx * left.dx + left.dy * left.dy).squareRoot() <= travel)
        #expect(abs(left.dx + right.dx) < 0.0001 && abs(left.dy - right.dy) < 0.0001)
    }
    #expect(Gaze.styledOffset(.follow, isLeft: true, elapsed: 1, travel: travel) == .zero)
}
