import CoreGraphics
import Foundation

/// What the eyes feel. Each mood is one pose; the app eases between poses.
public enum Mood: Sendable, Equatable, CaseIterable {
    case calm
    /// A sudden fast sweep of the pointer.
    case surprised
    /// Made to go cross-eyed twice in a row.
    case annoyed
    /// The pointer is being shaken about: seen it, not impressed.
    case smug
    /// The pointer has not moved for a minute.
    case drowsy
    /// The pointer has not moved for three minutes.
    case asleep
}

/// The shape of both eyes at one instant. Lids are a share of the eye's height.
public struct EyePose: Sendable, Equatable {
    /// How far the upper lid comes down: 0 open, 1 at the bottom.
    public var upperLid: CGFloat
    /// How far the lower lid comes up.
    public var lowerLid: CGFloat
    /// Tilt of the upper lid. Positive lowers the inner end (a frown), negative the outer end (sleepy).
    public var slant: CGFloat
    public var eyeScale: CGFloat
    public var pupilScale: CGFloat

    public init(upperLid: CGFloat = 0, lowerLid: CGFloat = 0, slant: CGFloat = 0, eyeScale: CGFloat = 1, pupilScale: CGFloat = 1) {
        self.upperLid = upperLid
        self.lowerLid = lowerLid
        self.slant = slant
        self.eyeScale = eyeScale
        self.pupilScale = pupilScale
    }

    public static let open = EyePose()

    public var isClosed: Bool { upperLid + lowerLid >= 0.999 }

    /// This pose with the lids shut by `amount` (0 none, 1 fully), for a blink.
    public func blinking(_ amount: CGFloat) -> EyePose {
        guard amount > 0 else { return self }
        var pose = self
        // The upper lid does most of the work, as in a real blink.
        pose.lowerLid = lowerLid + (max(lowerLid, 0.3) - lowerLid) * amount
        pose.upperLid = upperLid + (1 - pose.lowerLid - upperLid) * amount
        pose.slant = slant * (1 - amount)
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
            slant: step(slant, target.slant), eyeScale: step(eyeScale, target.eyeScale),
            pupilScale: step(pupilScale, target.pupilScale))
    }
}

extension Mood {
    /// Small changes on purpose: the eyes stay two quiet circles in the menu bar.
    public var pose: EyePose {
        switch self {
        case .calm: .open
        case .surprised: EyePose(eyeScale: 1.08, pupilScale: 0.76)
        case .annoyed: EyePose(upperLid: 0.3, lowerLid: 0.08, slant: 0.4)
        case .smug: EyePose(upperLid: 0.4, lowerLid: 0.14)
        case .drowsy: EyePose(upperLid: 0.52, lowerLid: 0.06, slant: -0.14)
        case .asleep: EyePose(upperLid: 0.7, lowerLid: 0.3)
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
    private var lastSurprise = -TimeInterval.infinity
    private var lastSmug = -TimeInterval.infinity

    public init() {}

    /// - Parameters:
    ///   - pointer: where the pointer is.
    ///   - eyes: the point between the two eyes, in the same coordinates.
    ///   - now: a clock in seconds that never goes backward.
    public mutating func update(pointer: CGPoint, eyes: CGPoint, now: TimeInterval) -> Mood {
        if let last = samples.last, distance(last.point, pointer) > 0.5 { lastMove = now }
        if lastMove == nil { lastMove = now }
        samples.append((now, pointer))
        samples.removeAll { now - $0.time > tuning.shakeWindow }
        if let current = timed, current.until <= now { timed = nil }

        noteCrossing(pointer: pointer, eyes: eyes, now: now)
        if timed?.mood != .annoyed {
            if reversals() >= tuning.shakeReversals, now - lastSmug > tuning.smugCooldown {
                timed = (.smug, now + tuning.smugDuration)
                lastSmug = now
            } else if timed == nil, travelled(since: now - tuning.flickWindow) >= tuning.flickDistance,
                      now - lastSurprise > tuning.surpriseCooldown {
                timed = (.surprised, now + tuning.surpriseDuration)
                lastSurprise = now
            }
        }
        if let current = timed { return current.mood }
        let still = now - (lastMove ?? now)
        if still >= tuning.asleepAfter { return .asleep }
        if still >= tuning.drowsyAfter { return .drowsy }
        return .calm
    }

    private mutating func noteCrossing(pointer: CGPoint, eyes: CGPoint, now: TimeInterval) {
        let gap = distance(pointer, eyes)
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

    /// Changes of direction in the sample window, on whichever axis has more.
    private func reversals() -> Int {
        func count(_ axis: (CGPoint) -> CGFloat) -> Int {
            var turns = 0, direction: CGFloat = 0, anchor: CGFloat?
            for sample in samples {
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
