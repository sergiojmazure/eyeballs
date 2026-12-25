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
    var engine: MoodEngine
    var now: TimeInterval = 100
    var pointer = CGPoint(x: 400, y: 300)
    let eyes = CGPoint(x: 1000, y: 900)
    var seen: Set<String> = []
    var optionHeld = false

    /// - Parameters:
    ///   - rare: how often gestures get their rare answer: 0 never, 1 always.
    ///   - winks: share of first taps answered with a wink instead of a startled blink.
    init(rare: Double = 0, winks: Double = 0) {
        engine = MoodEngine(seed: 1)
        engine.tuning.rareChance = rare
        engine.tuning.winkShare = winks
        // No looks at the camera or mischief unless a test asks: they come by chance.
        engine.tuning.asideChance = 0
        engine.tuning.mischiefEvery = 1e9...2e9
    }

    var leftEye: CGPoint { CGPoint(x: eyes.x - 9.5, y: eyes.y) }
    var rightEye: CGPoint { CGPoint(x: eyes.x + 9.5, y: eyes.y) }

    @discardableResult
    mutating func tick() -> Mood {
        now += 1.0 / 60
        let mood = engine.update(pointer: pointer, eyes: eyes, now: now, optionHeld: optionHeld)
        seen.insert("\(mood)")
        return mood
    }

    /// Clicks the eyes and gives the answer a moment to show.
    @discardableResult
    mutating func tap() -> Mood {
        engine.tap(now: now)
        return wait(0.3)
    }

    /// Turns the scroll wheel over the eyes for `seconds`.
    @discardableResult
    mutating func tickle(_ seconds: TimeInterval) -> Mood {
        var mood = Mood.calm
        for _ in 0..<max(1, Int(seconds * 60)) {
            engine.tickle(now: now)
            mood = tick()
        }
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

@Test func pokingThemGetsADifferentGoodHumouredAnswerEachTime() {
    var session = Session()
    _ = session.poke()
    #expect(session.poke() == .laughing)
    #expect(session.poke() == .happy)
    #expect(session.poke() == .crossEyed)
    #expect(session.poke() == .skeptical)
    #expect(!session.seen.contains("annoyed"))
    #expect(session.wait(3) == .calm)
}

@Test func pokingThemAtASteadyPaceStillChangesTheAnswer() {
    var session = Session()
    _ = session.poke()
    var answers: [Mood] = []
    for _ in 0..<8 {
        session.wait(2)
        answers.append(session.poke())
    }
    #expect(answers == [.laughing, .happy, .crossEyed, .skeptical, .laughing, .happy, .crossEyed, .skeptical])
}

@Test func onlyPesteringThemAnnoysAndItWearsOff() {
    var session = Session()
    for _ in 0..<5 { _ = session.poke() }
    #expect(session.poke() == .annoyed)
    // Poking them while they sulk does not make it longer.
    _ = session.poke()
    #expect(session.wait(4) == .calm)
    // The grudge: they turn away, glance back, and turn away again.
    #expect(session.seen.contains("sulking"))
    #expect(Mood.sulking.gaze == .opposite)
}

@Test func afterAGrudgeTheyStayInAGoodMoodForAWhile() {
    var session = Session()
    for _ in 0..<6 { _ = session.poke() }
    session.wait(5)
    session.seen = []
    for _ in 0..<8 { _ = session.poke() }
    for _ in 0..<5 { session.tap() }
    #expect(!session.seen.contains("annoyed") && !session.seen.contains("sulking"))
    // Once the truce is over they can lose their patience again.
    session.wait(45)
    for _ in 0..<5 { _ = session.poke() }
    #expect(session.poke() == .annoyed)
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
    // Between the two eyes: resting on one of them would cover it instead.
    session.move(to: CGPoint(x: session.eyes.x, y: session.eyes.y - 3), over: 1)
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

// MARK: Play

@Test func aTapGetsAStartledBlinkOrAWink() {
    var blinks = Session(winks: 0)
    blinks.wait(1)
    blinks.engine.tap(now: blinks.now)
    #expect(blinks.wait(0.1) == .flinching)
    #expect(blinks.wait(0.3) == .surprised)
    #expect(blinks.wait(1) == .calm)

    var winks = Session(winks: 1)
    winks.wait(1)
    #expect(winks.tap() == .winking)

    var rare = Session(rare: 1)
    rare.wait(1)
    #expect(rare.tap() == .winkingLeft)
    #expect(Mood.winkingLeft.poses.left.isClosed && !Mood.winkingLeft.poses.right.isClosed)
}

@Test func tappingAgainAndAgainAnnoysThemAndThenTheyPlayDead() {
    var session = Session()
    session.wait(1)
    session.tap()
    session.tap()
    #expect(session.tap() == .laughing)
    #expect(session.tap() == .skeptical)
    #expect(session.tap() == .annoyed)
    #expect(session.tap() == .playingDead)
    // One eye opens to see whether the coast is clear, then shuts again.
    #expect(session.wait(1.6) == .peekingOne)
    #expect(session.wait(1) == .playingDead)
    #expect(session.wait(1) == .aside)
    #expect(session.wait(1) == .calm)
    let peek = Mood.peekingOne.poses
    #expect(peek.right.isClosed && !peek.left.isClosed)
}

@Test func aTapWhileTheyPlayDeadOnlyGetsAPeek() {
    var session = Session()
    session.wait(1)
    for _ in 0..<6 { session.tap() }
    #expect(session.tap() == .peekingOne)
    #expect(session.wait(0.5) == .playingDead)
}

@Test func tapsFarApartNeverAnnoy() {
    var session = Session()
    for _ in 0..<8 {
        session.wait(5)
        session.tap()
    }
    #expect(!session.seen.contains("annoyed") && !session.seen.contains("playingDead"))
}

@Test func ticklingMakesThemLaughThenCryThenDizzy() {
    var session = Session()
    session.wait(1)
    #expect(session.tickle(0.5) == .laughing)
    #expect(session.wait(0.4) == .laughing)
    #expect(session.wait(1) == .calm)

    #expect(session.tickle(3) == .crying)
    #expect(session.wait(1) == .happy)
    session.wait(3)

    session.tickle(6)
    #expect(session.wait(1) == .dizzy)
    #expect(session.wait(1.8) == .aside)
    #expect(session.wait(1) == .calm)
    #expect(Mood.laughing.tremble > 0 && Mood.crying.sheddingTears && !Mood.laughing.sheddingTears)
}

@Test func nowAndThenTheyHoldTheLaughterInAndThenBurst() {
    var session = Session(rare: 1)
    session.wait(1)
    #expect(session.tickle(1) == .straining)
    #expect(session.wait(1) == .laughing)
    #expect(session.wait(2) == .calm)
    // Tickled past the two seconds they can hold it, they laugh anyway.
    #expect(session.tickle(1.9) == .straining)
    #expect(session.tickle(0.5) == .laughing)
}

@Test func restingOnOneEyeShutsItAndLaterBoth() {
    var session = Session()
    session.move(to: session.leftEye, over: 1)
    #expect(session.wait(0.5) == .calm)
    #expect(session.wait(0.6) == .coveredLeft)
    #expect(session.wait(3.5) == .resigned)
    session.move(to: session.rightEye, over: 0.2)
    #expect(session.wait(1) == .coveredRight)
    session.move(to: CGPoint(x: 400, y: 300), over: 1)
    #expect(session.wait(0.5) == .calm)
    #expect(Mood.coveredLeft.poses.left.isClosed && !Mood.coveredLeft.poses.right.isClosed)
    #expect(Mood.coveredRight.poses.right.isClosed && !Mood.coveredRight.poses.left.isClosed)
}

@Test func nowAndThenTheCoveredEyePeepsOut() {
    var session = Session(rare: 1)
    session.move(to: session.rightEye, over: 1)
    #expect(session.wait(1) == .peepingRight)
    #expect(Mood.peepingRight.gaze == .peepRight)
    #expect(!Mood.peepingRight.poses.right.isClosed)
}

@Test func aTapOnAnEyeIsNotCoveringIt() {
    var session = Session()
    session.move(to: session.leftEye, over: 1)
    session.wait(0.3)
    session.engine.tap(now: session.now)
    // The startled blink runs its course, then a pause before the eye counts as covered.
    #expect(session.wait(1.2) == .calm)
    #expect(session.wait(0.5) == .coveredLeft)
}

@Test func dashingAtTheEyesFrightensThemOnce() {
    var session = Session()
    session.wait(1)
    session.move(to: session.eyes, over: 0.25)
    #expect(session.wait(0.2) == .flinching)
    #expect(session.wait(0.5) == .peekingOne)
    #expect(session.wait(1) == .calm)
    // The second time they have seen it before.
    session.move(to: CGPoint(x: 400, y: 300), over: 1)
    session.move(to: CGPoint(x: session.eyes.x, y: session.eyes.y - 4), over: 0.25)
    #expect(session.wait(0.2) == .smug)
    #expect(session.wait(1.7) == .aside)
}

@Test func dashingPastTheEyesDoesNotFrightenThem() {
    var session = Session()
    session.wait(1)
    session.move(to: CGPoint(x: 1600, y: 1500), over: 0.5)
    session.wait(1)
    #expect(!session.seen.contains("flinching"))
}

@Test func aFrightSometimesLeavesThemCrossEyed() {
    var session = Session(rare: 1)
    session.wait(1)
    session.move(to: session.eyes, over: 0.25)
    #expect(session.wait(0.8) == .crossEyed)
    let travel = EyeGeometry().travel
    let left = Gaze.styledOffset(.crossed, isLeft: true, elapsed: 0, travel: travel)
    let right = Gaze.styledOffset(.crossed, isLeft: false, elapsed: 0, travel: travel)
    #expect(left.dx > 0 && right.dx < 0)
}

@Test func draggingSomethingOverThemTemptsThemAndTheyMissItAfter() {
    var session = Session()
    session.move(to: session.eyes, over: 1)
    session.engine.tempt(true, now: session.now)
    #expect(session.wait(3) == .greedy)
    // The file is carried away, and they watch it go.
    session.engine.tempt(false, now: session.now)
    #expect(session.move(to: CGPoint(x: 700, y: 600), over: 1) == .longing)
    #expect(session.wait(2) == .calm)
    #expect(Mood.greedy.poses.left.pupilScale > 1.2)
}

@Test func aSlowPendulumEntrancesThemAndPutsThemToSleep() {
    var session = Session()
    session.move(to: CGPoint(x: session.eyes.x - 12, y: session.eyes.y), over: 1)
    var moods: [Mood] = []
    for swing in 0..<7 {
        let side: CGFloat = swing.isMultiple(of: 2) ? 12 : -12
        moods.append(session.move(to: CGPoint(x: session.eyes.x + side, y: session.eyes.y), over: 0.5))
    }
    #expect(moods[1] == .calm)
    #expect(moods[3] == .entranced)
    #expect(session.wait(1.5) == .asleep)
    #expect(session.wait(6) != .asleep)
}

@Test func aFastWiggleOverTheEyesIsNotAPendulum() {
    var session = Session()
    session.move(to: CGPoint(x: session.eyes.x - 12, y: session.eyes.y), over: 1)
    for swing in 0..<12 {
        let side: CGFloat = swing.isMultiple(of: 2) ? 12 : -12
        session.move(to: CGPoint(x: session.eyes.x + side, y: session.eyes.y), over: 0.1)
    }
    #expect(!session.seen.contains("entranced") && !session.seen.contains("asleep"))
}

@Test func holdingOptionNearbyMakesThemLookAtTheUser() {
    var session = Session()
    session.move(to: CGPoint(x: session.eyes.x - 60, y: session.eyes.y - 40), over: 1)
    session.optionHeld = true
    #expect(session.wait(1) == .attentive)
    #expect(Mood.attentive.gaze == .camera)
    // They do not stare forever.
    #expect(session.wait(4) == .calm)
    session.optionHeld = false
    session.wait(1)
    session.optionHeld = true
    #expect(session.wait(0.5) == .attentive)
    session.optionHeld = false
    #expect(session.wait(0.5) == .calm)

    var far = Session()
    far.optionHeld = true
    #expect(far.wait(1) == .calm)
}

@Test func onceInAWhileAnEyeLagsOrTheyLookTheWrongWay() {
    var session = Session()
    session.engine.tuning.mischiefEvery = 5...6
    for _ in 0..<12 {
        session.move(to: CGPoint(x: 600, y: 400), over: 1)
        session.move(to: CGPoint(x: 300, y: 200), over: 1)
    }
    let mischief = session.seen.intersection(["lazy", "contrary"])
    #expect(!mischief.isEmpty)
    #expect(session.seen.subtracting(["calm", "lazy", "contrary"]).isEmpty)
}

@Test func theEyesTheUserPlaysWithBeatEverythingElse() {
    var session = Session()
    _ = session.poke()
    _ = session.poke()
    #expect(session.wait(0.1) != .calm)
    // A tickle cuts into the grudge.
    session.move(to: session.eyes, over: 0.5)
    #expect(session.tickle(0.5) == .laughing)
}

@Test func styledPupilsStayInsideTheEye() {
    let travel = EyeGeometry().travel
    let follow = CGVector(dx: travel * 0.7, dy: -travel * 0.5)
    for style in [GazeStyle.away, .ahead, .camera, .opposite, .crossed, .lazy, .peepLeft, .peepRight] {
        for isLeft in [true, false] {
            let offset = Gaze.styledOffset(style, isLeft: isLeft, elapsed: 0.3, travel: travel, follow: follow)
            #expect((offset.dx * offset.dx + offset.dy * offset.dy).squareRoot() <= travel + 0.0001)
        }
    }
    // Looking the other way is away from wherever the pointer is.
    #expect(Gaze.styledOffset(.opposite, isLeft: true, elapsed: 0, travel: travel, follow: follow).dx < 0)
    #expect(abs(Gaze.tremble(amplitude: 0.7, elapsed: 0.37)) <= 0.7)
}

@Test func pupilsNeverJumpWhenTheMoodChangesWhereTheyLook() {
    let travel = EyeGeometry().travel
    let follow = CGVector(dx: travel * 0.9, dy: 0)
    let styles: [GazeStyle] = [.follow, .crossed, .camera, .away, .opposite, .ahead, .lazy, .peepLeft, .follow]
    for isLeft in [true, false] {
        var ease = PupilEase()
        // Following the pointer is immediate: no lag.
        #expect(ease.offset(toward: follow, style: .follow, travel: travel, dt: 1.0 / 60) == follow)
        #expect(!ease.isEasing)
        var last = follow
        for style in styles {
            let target = style == .follow ? follow
                : Gaze.styledOffset(style, isLeft: isLeft, elapsed: 0, travel: travel, follow: follow)
            for _ in 0..<60 {
                let next = ease.offset(toward: target, style: style, travel: travel, dt: 1.0 / 60)
                #expect(hypot(next.dx - last.dx, next.dy - last.dy) < 1)
                #expect(hypot(next.dx, next.dy) <= travel + 0.001)
                last = next
            }
            #expect(hypot(last.dx - target.dx, last.dy - target.dy) < 0.05)
        }
    }
}

@Test func aShrunkenEyeStillHoldsAPupilOnItsWay() {
    var ease = PupilEase()
    _ = ease.offset(toward: CGVector(dx: 4.9, dy: 0), style: .follow, travel: 4.9, dt: 0.016)
    let next = ease.offset(toward: .zero, style: .camera, travel: 2, dt: 0.016)
    #expect(hypot(next.dx, next.dy) <= 2.001)
}

/// Random pointer movement and gestures, at every rate the app ticks: whatever happens, the eyes
/// calm down on their own.
@Test(arguments: 1...8) func nothingTheUserDoesLeavesTheEyesStuck(seed: UInt64) {
    var random = SeededGenerator(state: seed)
    var engine = MoodEngine(seed: seed)
    let eyes = CGPoint(x: 1000, y: 900)
    var pointer = CGPoint(x: 400, y: 300), now: TimeInterval = 0, tempting = false
    for _ in 0..<150 {
        let near = Bool.random(using: &random)
        let reach: CGFloat = near ? 30 : 900
        let target = CGPoint(x: eyes.x + .random(in: -reach...reach, using: &random),
                             y: eyes.y + .random(in: -reach...reach, using: &random))
        let rate = [60.0, 30, 8, 2].randomElement(using: &random)!
        let steps = Int.random(in: 1...40, using: &random)
        let from = pointer, option = Int.random(in: 0..<6, using: &random) == 0
        for step in 1...steps {
            now += 1 / rate
            let t = CGFloat(step) / CGFloat(steps)
            pointer = CGPoint(x: from.x + (target.x - from.x) * t, y: from.y + (target.y - from.y) * t)
            switch Int.random(in: 0..<60, using: &random) {
            case 0: engine.tap(now: now)
            case 1...3: engine.tickle(now: now)
            case 4: engine.wink(now: now)
            case 5:
                tempting.toggle()
                engine.tempt(tempting, now: now)
            default: break
            }
            _ = engine.update(pointer: pointer, eyes: eyes, now: now, optionHeld: option)
        }
    }
    engine.tempt(false, now: now)
    pointer = CGPoint(x: 300, y: 200)
    var mood = Mood.calm
    for _ in 0..<(12 * 60) {
        now += 1.0 / 60
        mood = engine.update(pointer: pointer, eyes: eyes, now: now)
    }
    #expect(mood == .calm)
}
