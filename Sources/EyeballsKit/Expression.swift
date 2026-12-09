import CoreGraphics
import Foundation

/// What the eyes feel. Each mood is one pose per eye; the app eases between poses.
public enum Mood: Sendable, Equatable, CaseIterable {
    case calm
    /// A sudden fast sweep of the pointer.
    case surprised
    /// Made to go cross-eyed twice in a row.
    case annoyed
    /// The pointer is being shaken about: seen it, not impressed.
    case smug
    /// The pointer went round and round.
    case dizzy
    /// The pointer came back after the eyes fell asleep.
    case happy
    /// The pointer sits on the eyes and stares: they look away.
    case shy
    /// The pointer creeps up on the eyes: one of them narrows.
    case skeptical
    /// The user clicked the eyes.
    case winking
    /// The pointer has not moved for a minute.
    case drowsy
    /// The pointer has not moved for three minutes.
    case asleep
}

/// Where the pupils go: at the pointer, or somewhere a mood sends them.
public enum GazeStyle: Sendable, Equatable {
    case follow
    /// Both pupils look down and to the side, away from whatever is in front.
    case away
    /// The pupils circle, each its own way.
    case spin
    /// Both pupils look straight out, a touch upward, clear of a smiling lower lid.
    case ahead
}

/// The shape of one eye at one instant. Lids are a share of the eye's height.
public struct EyePose: Sendable, Equatable {
    /// How far the upper lid comes down: 0 open, 1 at the bottom.
    public var upperLid: CGFloat
    /// How far the lower lid comes up.
    public var lowerLid: CGFloat
    /// Tilt of the upper lid. Positive lowers the inner end (a frown), negative the outer end (sleepy).
    public var slant: CGFloat
    /// How much the middle of the lower lid rises above its ends, as a smile pushes it up.
    public var cheek: CGFloat
    public var eyeScale: CGFloat
    public var pupilScale: CGFloat

    public init(
        upperLid: CGFloat = 0, lowerLid: CGFloat = 0, slant: CGFloat = 0, cheek: CGFloat = 0,
        eyeScale: CGFloat = 1, pupilScale: CGFloat = 1
    ) {
        self.upperLid = upperLid
        self.lowerLid = lowerLid
        self.slant = slant
        self.cheek = cheek
        self.eyeScale = eyeScale
        self.pupilScale = pupilScale
    }

    public static let open = EyePose()
    public static let shut = EyePose(upperLid: 0.7, lowerLid: 0.3)

    public var isClosed: Bool { upperLid + lowerLid >= 0.999 }

    /// This pose with the lids shut by `amount` (0 none, 1 fully), for a blink.
    public func blinking(_ amount: CGFloat) -> EyePose {
        guard amount > 0 else { return self }
        var pose = self
        // The upper lid does most of the work, as in a real blink.
        pose.lowerLid = lowerLid + (max(lowerLid, 0.3) - lowerLid) * amount
        pose.upperLid = upperLid + (1 - pose.lowerLid - upperLid) * amount
        pose.slant = slant * (1 - amount)
        pose.cheek = cheek * (1 - amount)
        return pose
    }

    /// A step from this pose toward `target`: an ease-out that covers most of the way in `timeConstant` seconds.
    public func approaching(_ target: EyePose, dt: TimeInterval, timeConstant: TimeInterval = 0.09) -> EyePose {
        let k = CGFloat(1 - exp(-max(dt, 0) / timeConstant))
        func step(_ from: CGFloat, _ to: CGFloat) -> CGFloat {
            let next = from + (to - from) * k
            return abs(to - next) < 0.003 ? to : next
        }
        return EyePose(
            upperLid: step(upperLid, target.upperLid), lowerLid: step(lowerLid, target.lowerLid),
            slant: step(slant, target.slant), cheek: step(cheek, target.cheek),
            eyeScale: step(eyeScale, target.eyeScale), pupilScale: step(pupilScale, target.pupilScale))
    }
}

/// One pose for each eye.
public struct EyePoses: Sendable, Equatable {
    public var left: EyePose
    public var right: EyePose

    public init(left: EyePose, right: EyePose) {
        self.left = left
        self.right = right
    }

    public init(both pose: EyePose) { self.init(left: pose, right: pose) }

    public static let open = EyePoses(both: .open)

    public func blinking(_ amount: CGFloat) -> EyePoses {
        EyePoses(left: left.blinking(amount), right: right.blinking(amount))
    }

    public func approaching(_ target: EyePoses, dt: TimeInterval) -> EyePoses {
        EyePoses(left: left.approaching(target.left, dt: dt), right: right.approaching(target.right, dt: dt))
    }
}

extension Mood {
    /// Small changes on purpose: the eyes stay two quiet circles in the menu bar.
    public var poses: EyePoses {
        switch self {
        case .calm: .open
        case .surprised: EyePoses(both: EyePose(eyeScale: 1.08, pupilScale: 0.76))
        case .annoyed: EyePoses(both: EyePose(upperLid: 0.3, lowerLid: 0.08, slant: 0.4))
        case .smug: EyePoses(both: EyePose(upperLid: 0.4, lowerLid: 0.14))
        case .dizzy: EyePoses(left: EyePose(upperLid: 0.1), right: EyePose(upperLid: 0.24))
        case .happy: EyePoses(both: EyePose(lowerLid: 0.12, cheek: 0.3))
        case .shy: EyePoses(both: EyePose(upperLid: 0.16, lowerLid: 0.1))
        case .skeptical: EyePoses(
            left: EyePose(upperLid: 0.38, lowerLid: 0.1, slant: 0.12), right: EyePose(eyeScale: 1.04))
        case .winking: EyePoses(left: .open, right: .shut)
        case .drowsy: EyePoses(both: EyePose(upperLid: 0.52, lowerLid: 0.06, slant: -0.14))
        case .asleep: EyePoses(both: .shut)
        }
    }

    public var gaze: GazeStyle {
        switch self {
        case .dizzy: .spin
        case .shy: .away
        case .happy: .ahead
        default: .follow
        }
    }
}

extension Gaze {
    /// Where a mood sends one pupil when it is not following the pointer.
    ///
    /// - Parameters:
    ///   - style: any style but `.follow`, which gives zero.
    ///   - isLeft: which eye.
    ///   - elapsed: seconds since the style began.
    ///   - travel: the farthest the pupil may move from the center.
    public static func styledOffset(_ style: GazeStyle, isLeft: Bool, elapsed: TimeInterval, travel: CGFloat) -> CGVector {
        switch style {
        case .follow:
            return .zero
        case .away:
            return CGVector(dx: -0.8 * travel, dy: -0.4 * travel)
        case .ahead:
            return CGVector(dx: 0, dy: 0.35 * travel)
        case .spin:
            // A little over one turn a second, the two pupils half a turn apart and going opposite ways.
            let turn = elapsed * 2 * .pi * 1.1
            let angle = isLeft ? turn : .pi - turn
            return CGVector(dx: cos(angle) * 0.6 * travel, dy: sin(angle) * 0.6 * travel)
        }
    }
}

/// Reads the pointer's movement and decides the mood. Feed it every tick.
public struct MoodEngine: Sendable {
    public struct Tuning: Sendable {
        /// Surprise: this many points travelled within `flickWindow` seconds.
        public var flickDistance: CGFloat = 700
        public var flickWindow: TimeInterval = 0.25
        public var surpriseDuration: TimeInterval = 1.3
        public var surpriseCooldown: TimeInterval = 15
        /// Annoyance: the pointer comes within `crossRadius` of the point between the eyes
        /// `crossCount` times in `crossWindow` seconds. It must leave past `crossExit` to count again.
        public var crossRadius: CGFloat = 16
        public var crossExit: CGFloat = 48
        public var crossCount = 2
        public var crossWindow: TimeInterval = 10
        public var annoyedDuration: TimeInterval = 4
        /// Smugness: this many changes of direction within `shakeWindow` seconds.
        public var shakeReversals = 4
        public var shakeWindow: TimeInterval = 1.2
        public var shakeStride: CGFloat = 14
        public var smugDuration: TimeInterval = 3.5
        public var smugCooldown: TimeInterval = 30
        /// Dizziness: the pointer goes round `spinTurns` times within `spinWindow` seconds.
        public var spinTurns = 2.0
        public var spinWindow: TimeInterval = 3
        public var spinStride: CGFloat = 10
        public var dizzyDuration: TimeInterval = 2.5
        public var dizzyCooldown: TimeInterval = 30
        /// Joy: how long the eyes smile when the pointer wakes them.
        public var happyDuration: TimeInterval = 2.5
        /// Shyness: the pointer stays within `shyRadius` of the eyes for `shyDwell` seconds.
        public var shyRadius: CGFloat = 22
        public var shyDwell: TimeInterval = 3
        public var shyDuration: TimeInterval = 4
        public var shyCooldown: TimeInterval = 20
        /// Skepticism: over `creepWindow` seconds the pointer gets `creepApproach` points closer,
        /// travelling no more than `creepPath`, and ends up within `creepRange` of the eyes.
        public var creepWindow: TimeInterval = 1
        public var creepApproach: CGFloat = 30
        public var creepPath: CGFloat = 160
        /// Fastest the pointer may go, in points a second, and still count as creeping.
        public var creepSpeed: CGFloat = 400
        public var creepRange: ClosedRange<CGFloat> = 40...110
        public var skepticalDuration: TimeInterval = 3
        public var skepticalCooldown: TimeInterval = 30
        public var winkDuration: TimeInterval = 0.55
        public var drowsyAfter: TimeInterval = 60
        public var asleepAfter: TimeInterval = 180
        public init() {}
    }

    public var tuning = Tuning()
    private var samples: [(time: TimeInterval, point: CGPoint)] = []
    private var lastMove: TimeInterval?
    private var timed: (mood: Mood, until: TimeInterval)?
    private var crossEntries: [TimeInterval] = []
    private var isCrossed = false
    private var dwellStart: TimeInterval?
    private var lastSeen: [Mood: TimeInterval] = [:]

    public init() {}

    /// The user clicked the eyes: wink back.
    public mutating func wink(now: TimeInterval) {
        timed = (.winking, now + tuning.winkDuration)
    }

    /// - Parameters:
    ///   - pointer: where the pointer is.
    ///   - eyes: the point between the two eyes, in the same coordinates.
    ///   - now: a clock in seconds that never goes backward.
    public mutating func update(pointer: CGPoint, eyes: CGPoint, now: TimeInterval) -> Mood {
        let moved = samples.last.map { distance($0.point, pointer) > 0.5 } ?? false
        let wasAsleep = now - (lastMove ?? now) >= tuning.asleepAfter
        if moved || lastMove == nil { lastMove = now }
        samples.append((now, pointer))
        let keep = max(tuning.shakeWindow, tuning.spinWindow, tuning.creepWindow + 0.2)
        samples.removeAll { now - $0.time > keep }
        if let current = timed, current.until <= now { timed = nil }

        let gap = distance(pointer, eyes)
        noteCrossing(gap: gap, now: now)
        if gap < tuning.shyRadius {
            if dwellStart == nil { dwellStart = now }
        } else {
            dwellStart = nil
        }

        // Strongest reactions first. Annoyance and a wink are never interrupted.
        if timed?.mood != .annoyed, timed?.mood != .winking {
            let spinning = abs(turns())
            if spinning >= tuning.spinTurns, rested(.dizzy, tuning.dizzyCooldown, now) {
                start(.dizzy, tuning.dizzyDuration, now)
            } else if spinning < 1, timed?.mood != .dizzy, reversals(since: now - tuning.shakeWindow) >= tuning.shakeReversals,
                      rested(.smug, tuning.smugCooldown, now) {
                // Going round also reverses on each axis: that is dizziness, not a shake.
                start(.smug, tuning.smugDuration, now)
            } else if timed == nil {
                if moved, wasAsleep {
                    start(.happy, tuning.happyDuration, now)
                } else if travelled(since: now - tuning.flickWindow) >= tuning.flickDistance,
                          rested(.surprised, tuning.surpriseCooldown, now) {
                    start(.surprised, tuning.surpriseDuration, now)
                } else if let began = dwellStart, now - began >= tuning.shyDwell,
                          rested(.shy, tuning.shyCooldown, now) {
                    start(.shy, tuning.shyDuration, now)
                } else if isCreepingUp(gap: gap, eyes: eyes, now: now), rested(.skeptical, tuning.skepticalCooldown, now) {
                    start(.skeptical, tuning.skepticalDuration, now)
                }
            }
        }
        if let current = timed { return current.mood }
        let still = now - (lastMove ?? now)
        if still >= tuning.asleepAfter { return .asleep }
        if still >= tuning.drowsyAfter { return .drowsy }
        return .calm
    }

    private mutating func start(_ mood: Mood, _ duration: TimeInterval, _ now: TimeInterval) {
        timed = (mood, now + duration)
        lastSeen[mood] = now
    }

    private func rested(_ mood: Mood, _ cooldown: TimeInterval, _ now: TimeInterval) -> Bool {
        guard let last = lastSeen[mood] else { return true }
        return now - last > cooldown
    }

    private mutating func noteCrossing(gap: CGFloat, now: TimeInterval) {
        if isCrossed {
            if gap > tuning.crossExit { isCrossed = false }
            return
        }
        guard gap < tuning.crossRadius else { return }
        isCrossed = true
        crossEntries.removeAll { now - $0 > tuning.crossWindow }
        crossEntries.append(now)
        // Once annoyed, every new poke keeps it annoyed.
        if timed?.mood == .annoyed || crossEntries.count >= tuning.crossCount {
            timed = (.annoyed, now + tuning.annoyedDuration)
            crossEntries.removeAll()
        }
    }

    /// Length of the pointer's path since `start`.
    private func travelled(since start: TimeInterval) -> CGFloat {
        let recent = samples.filter { $0.time >= start }
        return zip(recent, recent.dropFirst()).reduce(0) { $0 + distance($1.0.point, $1.1.point) }
    }

    /// True when the pointer has been edging toward the eyes, slowly, and is now close.
    private func isCreepingUp(gap: CGFloat, eyes: CGPoint, now: TimeInterval) -> Bool {
        guard tuning.creepRange.contains(gap) else { return false }
        let start = now - tuning.creepWindow
        // Needs a sample from about a window ago: without one the pointer only just began moving.
        guard let before = samples.first(where: { $0.time >= start }), now - before.time >= tuning.creepWindow * 0.8 else {
            return false
        }
        guard distance(before.point, eyes) - gap >= tuning.creepApproach, travelled(since: start) <= tuning.creepPath else {
            return false
        }
        // The tail end of a dash also covers little ground: no step in the window may be fast.
        let recent = samples.filter { $0.time >= start }
        return zip(recent, recent.dropFirst()).allSatisfy { a, b in
            distance(a.point, b.point) <= tuning.creepSpeed * CGFloat(max(b.time - a.time, 0.001))
        }
    }

    /// Whole turns the pointer's heading has made in the spin window; the sign is the direction.
    private func turns() -> Double {
        guard let newest = samples.last else { return 0 }
        var total = 0.0, heading: Double?, anchor: CGPoint?
        for sample in samples where newest.time - sample.time <= tuning.spinWindow {
            guard let from = anchor else { anchor = sample.point; continue }
            guard distance(from, sample.point) >= tuning.spinStride else { continue }
            let next = Double(atan2(sample.point.y - from.y, sample.point.x - from.x))
            if let last = heading {
                var change = next - last
                if change > .pi { change -= 2 * .pi }
                if change < -.pi { change += 2 * .pi }
                // A near about-turn is a shake, not part of a circle, and its sign is noise.
                if abs(change) < 2.4 { total += change } else { total = 0 }
            }
            heading = next
            anchor = sample.point
        }
        return total / (2 * .pi)
    }

    /// Changes of direction since `start`, on whichever axis has more.
    private func reversals(since start: TimeInterval) -> Int {
        func count(_ axis: (CGPoint) -> CGFloat) -> Int {
            var turns = 0, direction: CGFloat = 0, anchor: CGFloat?
            for sample in samples where sample.time >= start {
                let value = axis(sample.point)
                guard let from = anchor else { anchor = value; continue }
                let delta = value - from
                // Ignore jitter: a stride must be long enough to count.
                guard abs(delta) >= tuning.shakeStride else {
                    // Keep the farthest point reached as the anchor.
                    if direction != 0, delta * direction > 0 { anchor = value }
                    continue
                }
                let sign: CGFloat = delta > 0 ? 1 : -1
                if direction != 0, sign != direction { turns += 1 }
                direction = sign
                anchor = value
            }
            return turns
        }
        return max(count(\.x), count(\.y))
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
    }
}

/// Blinks at an unhurried pace, about half as often as a person, now and then twice in a row.
public struct Blinker<Generator: RandomNumberGenerator> {
    /// Seconds between blinks.
    public var interval: ClosedRange<TimeInterval> = 5...14
    public var doubleBlinkChance = 0.12
    public static var closeTime: TimeInterval { 0.07 }
    public static var holdTime: TimeInterval { 0.03 }
    public static var openTime: TimeInterval { 0.14 }
    public static var duration: TimeInterval { closeTime + holdTime + openTime }

    private var generator: Generator
    private var start: TimeInterval?
    private var next: TimeInterval?

    public init(generator: Generator) { self.generator = generator }

    public var isBlinking: Bool { start != nil }

    /// How shut the lids are at `now`: 0 open, 1 shut. Call it every tick.
    public mutating func closure(at now: TimeInterval) -> CGFloat {
        if let began = start {
            let elapsed = now - began
            if elapsed < Self.duration { return Self.curve(elapsed) }
            start = nil
            let again = Double.random(in: 0..<1, using: &generator) < doubleBlinkChance
            next = now + (again ? 0.12 : Double.random(in: interval, using: &generator))
            return 0
        }
        guard let due = next else {
            next = now + Double.random(in: interval, using: &generator)
            return 0
        }
        if now >= due { start = now }
        return 0
    }

    /// Puts off the next blink, for when the eyes are shut anyway.
    public mutating func rest(at now: TimeInterval) {
        start = nil
        next = now + Double.random(in: interval, using: &generator)
    }

    /// Lids shut fast and open more slowly.
    static func curve(_ elapsed: TimeInterval) -> CGFloat {
        func ease(_ x: Double) -> CGFloat { CGFloat(x * x * (3 - 2 * x)) }
        if elapsed < closeTime { return ease(elapsed / closeTime) }
        if elapsed < closeTime + holdTime { return 1 }
        return ease(1 - (elapsed - closeTime - holdTime) / openTime)
    }
}

extension Blinker where Generator == SystemRandomNumberGenerator {
    public init() { self.init(generator: SystemRandomNumberGenerator()) }
}
