import CoreGraphics
import Foundation

/// What the eyes feel. Each mood is one pose per eye; the app eases between poses.
public enum Mood: Sendable, Equatable, CaseIterable {
    case calm
    /// A sudden fast sweep of the pointer.
    case surprised
    /// Pestered without a break: the last step, never the first answer.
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

    // Play: what the eyes do when the user fiddles with them directly.

    /// Shut tight and a little smaller: a poke, or something coming at them fast.
    case flinching
    /// One eye opens a slit to check whether it is safe.
    case peekingOne
    /// A wink with the other eye, now and then.
    case winkingLeft
    /// A grudge: frowning and looking the other way.
    case sulking
    /// Poked too many times: they pretend to be asleep.
    case playingDead
    /// Tickled with the scroll wheel.
    case laughing
    /// Tickled for a long time: laughing with tears.
    case crying
    /// Trying not to laugh.
    case straining
    /// The pointer sits on one eye: that eye shuts.
    case coveredLeft
    case coveredRight
    /// The covered eye peeps out under its lid.
    case peepingLeft
    case peepingRight
    /// Covered for a long time: both shut, waiting it out.
    case resigned
    /// Both pupils turned in, after a fright.
    case crossEyed
    /// A file is being dragged over them: big hungry pupils.
    case greedy
    /// The file went away.
    case longing
    /// The pointer swings from eye to eye like a pendulum.
    case entranced
    /// The user holds Option nearby: they look out at the user.
    case attentive
    /// The same, with one lid raised.
    case incredulous
    /// A deadpan look at the camera after a gag.
    case aside
    /// One eye does not keep up.
    case lazy
    /// For a moment they look the wrong way.
    case contrary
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
    /// Both pupils dead center: looking out of the screen.
    case camera
    /// Both pupils look to the side the pointer is not on.
    case opposite
    /// Both pupils turn in toward the nose.
    case crossed
    /// The left eye follows; the right one barely moves.
    case lazy
    /// One eye looks down, under its lowered lid; the other follows.
    case peepLeft
    case peepRight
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
        case .asleep, .playingDead, .resigned: EyePoses(both: .shut)
        case .flinching: EyePoses(both: EyePose(upperLid: 0.62, lowerLid: 0.38, eyeScale: 0.92))
        case .peekingOne: EyePoses(left: EyePose(upperLid: 0.46, lowerLid: 0.2), right: .shut)
        case .winkingLeft: EyePoses(left: .shut, right: .open)
        case .sulking: EyePoses(both: EyePose(upperLid: 0.3, lowerLid: 0.08, slant: 0.4))
        case .laughing: EyePoses(both: EyePose(upperLid: 0.05, lowerLid: 0.2, cheek: 0.38))
        case .crying: EyePoses(both: EyePose(upperLid: 0.1, lowerLid: 0.3, cheek: 0.42))
        case .straining: EyePoses(both: EyePose(upperLid: 0.24, lowerLid: 0.24, pupilScale: 0.85))
        case .coveredLeft: EyePoses(left: .shut, right: .open)
        case .coveredRight: EyePoses(left: .open, right: .shut)
        case .peepingLeft: EyePoses(left: EyePose(upperLid: 0.58, lowerLid: 0.04), right: .open)
        case .peepingRight: EyePoses(left: .open, right: EyePose(upperLid: 0.58, lowerLid: 0.04))
        case .crossEyed: EyePoses(both: EyePose(eyeScale: 1.04))
        case .greedy: EyePoses(both: EyePose(eyeScale: 1.06, pupilScale: 1.4))
        case .longing: EyePoses(both: EyePose(upperLid: 0.2, slant: -0.3, pupilScale: 1.15))
        case .entranced: EyePoses(both: EyePose(upperLid: 0.18, pupilScale: 1.3))
        case .attentive: EyePoses(both: EyePose(pupilScale: 1.15))
        case .incredulous: EyePoses(
            left: EyePose(upperLid: 0.38, lowerLid: 0.1, slant: 0.12), right: EyePose(eyeScale: 1.04))
        case .aside: EyePoses(both: EyePose(upperLid: 0.16))
        case .lazy, .contrary: .open
        }
    }

    public var gaze: GazeStyle {
        switch self {
        case .dizzy: .spin
        case .shy: .away
        case .happy, .laughing, .crying: .ahead
        case .straining, .attentive, .incredulous, .aside: .camera
        case .sulking, .contrary: .opposite
        case .crossEyed: .crossed
        case .lazy: .lazy
        case .peepingLeft: .peepLeft
        case .peepingRight: .peepRight
        default: .follow
        }
    }

    /// How far, in points, the eyes shake up and down: laughter, or holding it in.
    public var tremble: CGFloat {
        switch self {
        case .laughing: 0.7
        case .crying: 0.9
        case .straining: 0.3
        default: 0
        }
    }

    public var sheddingTears: Bool { self == .crying }

    /// False when at least one eye is shut on purpose: a blink on top would only flicker.
    public var blinks: Bool {
        switch self {
        case .asleep, .winking, .winkingLeft, .flinching, .peekingOne, .playingDead, .resigned,
             .coveredLeft, .coveredRight, .peepingLeft, .peepingRight, .crying:
            false
        default:
            true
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
    public static func styledOffset(
        _ style: GazeStyle, isLeft: Bool, elapsed: TimeInterval, travel: CGFloat, follow: CGVector = .zero
    ) -> CGVector {
        switch style {
        case .follow:
            return .zero
        case .away:
            return CGVector(dx: -0.8 * travel, dy: -0.4 * travel)
        case .ahead:
            return CGVector(dx: 0, dy: 0.35 * travel)
        case .camera:
            return .zero
        case .opposite:
            return CGVector(dx: (follow.dx >= 0 ? -0.85 : 0.85) * travel, dy: -0.25 * travel)
        case .crossed:
            return CGVector(dx: (isLeft ? 0.8 : -0.8) * travel, dy: 0)
        case .lazy:
            return isLeft ? follow : CGVector(dx: follow.dx * 0.15, dy: follow.dy * 0.15)
        case .peepLeft:
            return isLeft ? CGVector(dx: 0, dy: -0.8 * travel) : follow
        case .peepRight:
            return isLeft ? follow : CGVector(dx: 0, dy: -0.8 * travel)
        case .spin:
            // A little over one turn a second, the two pupils half a turn apart and going opposite ways.
            let turn = elapsed * 2 * .pi * 1.1
            let angle = isLeft ? turn : .pi - turn
            return CGVector(dx: cos(angle) * 0.6 * travel, dy: sin(angle) * 0.6 * travel)
        }
    }

    /// The up-and-down shake of laughter at `elapsed` seconds, for a mood's `tremble`.
    public static func tremble(amplitude: CGFloat, elapsed: TimeInterval) -> CGFloat {
        amplitude * CGFloat(sin(elapsed * 2 * .pi * 9))
    }
}

/// Carries one pupil from where one gaze style left it to where the next one wants it, so it
/// never jumps. While the style stays the same the pupil goes exactly where it is told.
public struct PupilEase: Sendable {
    private var style = GazeStyle.follow
    private var from = CGVector.zero
    /// How much of `from` still shows: 1 just after a change of style, 0 once settled.
    private var remaining: CGFloat = 0
    private var shown = CGVector.zero

    public init() {}

    public var isEasing: Bool { remaining > 0 }

    /// Where to draw the pupil now, never farther than `travel` from the eye's center.
    public mutating func offset(
        toward target: CGVector, style newStyle: GazeStyle, travel: CGFloat, dt: TimeInterval
    ) -> CGVector {
        if newStyle != style {
            style = newStyle
            from = shown
            remaining = 1
        }
        if remaining > 0 {
            remaining *= CGFloat(exp(-max(dt, 0) / 0.15))
            if remaining < 0.01 { remaining = 0 }
        }
        var next = CGVector(dx: target.dx + (from.dx - target.dx) * remaining,
                            dy: target.dy + (from.dy - target.dy) * remaining)
        // The eye may have shrunk, or the pupil grown, since `from` was drawn.
        let reach = (next.dx * next.dx + next.dy * next.dy).squareRoot()
        if reach > travel, reach > 0 {
            next.dx *= travel / reach
            next.dy *= travel / reach
        }
        shown = next
        return next
    }
}

/// A small seeded source of chance, so the eyes vary and tests do not.
struct Dice: Sendable {
    var state: UInt64

    /// A number from 0 up to, not including, 1.
    mutating func unit() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        z ^= z >> 31
        return Double(z >> 11) / Double(1 << 53)
    }

    mutating func chance(_ probability: Double) -> Bool { unit() < probability }

    mutating func pick(in range: ClosedRange<TimeInterval>) -> TimeInterval {
        range.lowerBound + (range.upperBound - range.lowerBound) * unit()
    }
}

/// Reads the pointer's movement and what the user does to the eyes, and decides the mood.
/// Feed it every tick.
///
/// A mood is one beat of a short script: a flinch, then one eye peeking, then calm. Scripts have
/// a rank, and a new one only cuts in on a lower rank: what the user does on the eyes (3) beats a
/// grudge (2), which beats reactions to how the pointer moves far away (1).
public struct MoodEngine: Sendable {
    public struct Tuning: Sendable {
        /// Surprise: this many points travelled within `flickWindow` seconds.
        public var flickDistance: CGFloat = 700
        public var flickWindow: TimeInterval = 0.25
        public var surpriseDuration: TimeInterval = 1.3
        public var surpriseCooldown: TimeInterval = 15
        /// Pokes: the pointer comes within `crossRadius` of the point between the eyes, and must
        /// leave past `crossExit` to count again. From the `crossCount`th poke in `crossWindow`
        /// seconds each one gets a good-humoured answer, a different one each time; only the
        /// `annoyedAtPokes`th annoys them.
        public var crossRadius: CGFloat = 16
        public var crossExit: CGFloat = 48
        public var crossCount = 2
        public var annoyedAtPokes = 6
        public var crossWindow: TimeInterval = 12
        public var annoyedDuration: TimeInterval = 1.6
        /// The grudge after annoyance: they look away for `sulkDuration`, glance back, and look away again.
        public var sulkDuration: TimeInterval = 1.2
        public var glanceDuration: TimeInterval = 0.4
        /// After a grudge they stay in a good mood this long, whatever the user does.
        public var truce: TimeInterval = 45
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

        // Play. None of it has a cooldown: doing it again gets a different answer instead.

        /// How often a gesture gets its rare answer, and how often a reaction ends with a look at the camera.
        public var rareChance = 0.12
        public var asideChance = 0.3
        public var asideDuration: TimeInterval = 0.6
        /// Taps: one within `tapStreakGap` of the last adds to the streak. The first ones get a
        /// startled blink or a wink, then a giggle and a raised eyebrow, then annoyance, then the
        /// eyes play dead.
        public var tapStreakGap: TimeInterval = 4
        public var winkShare = 0.4
        public var giggleAtTaps = 3
        public var annoyedAtTaps = 5
        public var playDeadAtTaps = 6
        /// Tickling: laughter lasts `tickleLinger` past the last scroll, turns to tears after
        /// `cryAfter` seconds, and leaves the eyes dizzy after `dizzyAfterTickling`.
        public var tickleLinger: TimeInterval = 0.7
        public var cryAfter: TimeInterval = 2.5
        public var dizzyAfterTickling: TimeInterval = 5.5
        public var holdBackDuration: TimeInterval = 2
        /// Covering: the pointer within `coverRadius` of one eye's center for `coverDwell` seconds.
        /// Each eye sits `eyeOffset` to the side of the point between them.
        public var eyeOffset: CGFloat = 9.5
        public var coverRadius: CGFloat = 7
        public var coverDwell: TimeInterval = 0.8
        public var resignAfter: TimeInterval = 4
        /// A fright: `startleDash` points travelled in `startleWindow` seconds, ending at rest within `startleRange`.
        public var startleRange: CGFloat = 26
        public var startleDash: CGFloat = 450
        public var startleWindow: TimeInterval = 0.3
        /// A second fright within this long gets a tired look instead.
        public var startleMemory: TimeInterval = 20
        /// The pendulum: the pointer goes from `swingReach` on one side of the eyes to the other,
        /// staying within `swingBand` above or below, each swing taking at least `swingPace` seconds.
        public var swingReach: CGFloat = 6
        public var swingBand: CGFloat = 14
        public var swingPace: TimeInterval = 0.3
        public var entrancedAtSwings = 3
        public var asleepAtSwings = 6
        public var hypnosisDuration: TimeInterval = 3
        /// Attention: Option held with the pointer within `attentionRange`, for at most `attentionLimit` seconds.
        public var attentionRange: CGFloat = 150
        public var attentionLimit: TimeInterval = 4
        /// Mischief: once in a while, with the pointer past `mischiefDistance`, an eye lags or both look the wrong way.
        public var mischiefEvery: ClosedRange<TimeInterval> = 120...420
        public var mischiefDistance: CGFloat = 120
        public var mischiefDuration: TimeInterval = 0.7
        public var longingDuration: TimeInterval = 2.5
        public init() {}
    }

    /// Moods that last while something keeps happening, and which of them is running.
    private enum Held: Sendable { case none, tempt, tickle, attention, swing, cover }

    public var tuning = Tuning()
    private var samples: [(time: TimeInterval, point: CGPoint)] = []
    private var lastMove: TimeInterval?
    /// The beats still to play; the first is the current mood.
    private var script: [(mood: Mood, until: TimeInterval)] = []
    private var rank = 0
    private var held = Held.none
    private var dice: Dice
    private var crossEntries: [TimeInterval] = []
    /// Pokes in a row, each within `crossWindow` of the one before.
    private var pokeStreak = 0
    private var isCrossed = false
    private var dwellStart: TimeInterval?
    private var lastSeen: [Mood: TimeInterval] = [:]

    private var tapStreak = 0
    private var lastTap: TimeInterval?
    private var tickleStart: TimeInterval?
    private var lastTickle: TimeInterval?
    private var holdingBack = false
    private var tempting = false
    private var cover: (left: Bool, since: TimeInterval, peeps: Bool)?
    private var lastStartle: TimeInterval?
    private var lastGrudge: TimeInterval?
    private var swingSide = 0
    private var swings: [TimeInterval] = []
    private var swingIsLazy = false
    private var attention: (since: TimeInterval, mood: Mood)?
    private var nextMischief: TimeInterval?

    /// - Parameter seed: fixes the eyes' choices, for tests. Leave it out for a different run each time.
    public init(seed: UInt64? = nil) {
        dice = Dice(state: seed ?? UInt64.random(in: UInt64.min...UInt64.max))
    }

    // MARK: What the user does to the eyes

    /// The menu opened: a wink.
    public mutating func wink(now: TimeInterval) {
        play([(.winking, tuning.winkDuration)], rank: 3, now: now)
    }

    /// The user clicked the eyes. The answer depends on how many clicks came before.
    public mutating func tap(now: TimeInterval) {
        if let last = lastTap, now - last <= tuning.tapStreakGap { tapStreak += 1 } else { tapStreak = 1 }
        lastTap = now
        let aside: (Mood, TimeInterval) = (.aside, tuning.asideDuration)
        if script.first?.mood == .playingDead || script.first?.mood == .peekingOne && tapStreak > tuning.playDeadAtTaps {
            // Still playing dead: one eye checks who it is.
            play([(.peekingOne, 0.5), (.playingDead, 1.5), aside], rank: 3, now: now)
        } else if tapStreak >= tuning.playDeadAtTaps {
            play([(.playingDead, 1.6), (.peekingOne, 0.8), (.playingDead, 1.2), aside], rank: 3, now: now)
        } else if tapStreak >= tuning.annoyedAtTaps {
            if !sulk(rank: 3, now: now) { play([(.smug, 1.4), aside], rank: 3, now: now) }
        } else if tapStreak > tuning.giggleAtTaps {
            play([(.skeptical, 1.2), aside], rank: 3, now: now)
        } else if tapStreak == tuning.giggleAtTaps {
            play([(.laughing, 0.9), (.happy, 0.6)], rank: 3, now: now)
        } else {
            let roll = dice.unit()
            if roll < tuning.rareChance {
                play([(.winkingLeft, tuning.winkDuration)], rank: 3, now: now)
            } else if roll < tuning.rareChance + (1 - tuning.rareChance) * tuning.winkShare {
                play([(.winking, tuning.winkDuration)], rank: 3, now: now)
            } else {
                play([(.flinching, 0.16), (.surprised, 0.5)], rank: 3, now: now)
            }
        }
        // The pointer is on an eye to click it: that is not covering it yet.
        if cover != nil { cover?.since = script.last?.until ?? now }
    }

    /// The scroll wheel turned over the eyes. Call it for every scroll event.
    public mutating func tickle(now: TimeInterval) {
        if lastTickle == nil {
            tickleStart = now
            holdingBack = dice.chance(tuning.rareChance)
        }
        lastTickle = now
    }

    /// Something is being dragged over the eyes, or no longer is.
    public mutating func tempt(_ active: Bool, now: TimeInterval) {
        guard active != tempting else { return }
        tempting = active
        if !active { play([(.longing, tuning.longingDuration)], rank: 3, now: now) }
    }

    // MARK: Every tick

    /// - Parameters:
    ///   - pointer: where the pointer is.
    ///   - eyes: the point between the two eyes, in the same coordinates.
    ///   - now: a clock in seconds that never goes backward.
    ///   - optionHeld: whether the Option key is down.
    public mutating func update(pointer: CGPoint, eyes: CGPoint, now: TimeInterval, optionHeld: Bool = false) -> Mood {
        let moved = samples.last.map { distance($0.point, pointer) > 0.5 } ?? false
        let wasAsleep = now - (lastMove ?? now) >= tuning.asleepAfter
        if moved || lastMove == nil { lastMove = now }
        samples.append((now, pointer))
        let keep = max(tuning.shakeWindow, tuning.spinWindow, tuning.creepWindow + 0.2)
        samples.removeAll { now - $0.time > keep }
        while let beat = script.first, beat.until <= now { script.removeFirst() }
        if script.isEmpty {
            rank = 0
            held = .none
        }

        let gap = distance(pointer, eyes)
        noteCrossing(gap: gap, now: now)
        if gap < tuning.shyRadius {
            if dwellStart == nil { dwellStart = now }
        } else {
            dwellStart = nil
        }
        noteCover(pointer: pointer, eyes: eyes, now: now)
        noteSwing(pointer: pointer, eyes: eyes, now: now)

        if !playOnTheEyes(gap: gap, now: now, optionHeld: optionHeld), rank < 2 {
            reactToMovement(gap: gap, eyes: eyes, moved: moved, wasAsleep: wasAsleep, now: now)
        }
        if let current = script.first { return current.mood }
        let still = now - (lastMove ?? now)
        if still >= tuning.asleepAfter { return .asleep }
        if still >= tuning.drowsyAfter { return .drowsy }
        return .calm
    }

    /// Reactions to what happens on the eyes themselves. True when one of them took over this tick.
    private mutating func playOnTheEyes(gap: CGFloat, now: TimeInterval, optionHeld: Bool) -> Bool {
        if tempting {
            hold(.greedy, as: .tempt, now: now)
            return true
        }
        if let last = lastTickle, let began = tickleStart {
            let elapsed = now - began
            let stillHoldingBack = holdingBack && elapsed < tuning.holdBackDuration
            if now - last <= tuning.tickleLinger {
                let tearsAfter = tuning.cryAfter + (holdingBack ? tuning.holdBackDuration : 0)
                hold(stillHoldingBack ? .straining : elapsed >= tearsAfter ? .crying : .laughing, as: .tickle, now: now)
                return true
            }
            lastTickle = nil
            let aside: (Mood, TimeInterval) = (.aside, tuning.asideDuration)
            if stillHoldingBack {
                // The tickling stopped, and now they burst.
                play([(.laughing, 1.5)], rank: 3, now: now)
                return true
            } else if elapsed >= tuning.dizzyAfterTickling {
                play([(.dizzy, 2), aside], rank: 3, now: now)
                return true
            } else if elapsed >= tuning.cryAfter {
                play([(.happy, 0.9), aside], rank: 3, now: now)
                return true
            }
        }
        if optionHeld, gap < tuning.attentionRange {
            if attention == nil { attention = (now, dice.chance(tuning.rareChance) ? .incredulous : .attentive) }
            if let attention, now - attention.since < tuning.attentionLimit, yields(to: .attention) {
                hold(attention.mood, as: .attention, now: now)
                return true
            }
        } else {
            attention = nil
        }
        if rank < 3, isStartling(gap: gap, now: now) {
            let again = lastStartle.map { now - $0 <= tuning.startleMemory } ?? false
            lastStartle = now
            if again {
                play([(.smug, 1.6), (.aside, tuning.asideDuration)], rank: 3, now: now)
            } else if dice.chance(tuning.rareChance) {
                play([(.flinching, 0.5), (.crossEyed, 0.9)], rank: 3, now: now)
            } else {
                play([(.flinching, 0.5), (.peekingOne, 0.6)], rank: 3, now: now)
            }
            return true
        }
        if yields(to: .swing) {
            if swings.count >= tuning.asleepAtSwings {
                swings.removeAll()
                play([(.drowsy, 1), (.asleep, tuning.hypnosisDuration)], rank: 3, now: now)
                return true
            }
            if swings.count >= tuning.entrancedAtSwings, let last = swings.last, now - last < 1.5 {
                hold(swingIsLazy ? .lazy : .entranced, as: .swing, now: now)
                return true
            }
        }
        if let cover, now - cover.since >= tuning.coverDwell, yields(to: .cover) {
            let mood: Mood = if now - cover.since >= tuning.resignAfter {
                .resigned
            } else if cover.peeps {
                cover.left ? .peepingLeft : .peepingRight
            } else {
                cover.left ? .coveredLeft : .coveredRight
            }
            hold(mood, as: .cover, now: now)
            return true
        }
        return false
    }

    /// Reactions to how the pointer moves, anywhere on screen. These keep their pauses.
    private mutating func reactToMovement(gap: CGFloat, eyes: CGPoint, moved: Bool, wasAsleep: Bool, now: TimeInterval) {
        let spinning = abs(turns())
        if spinning >= tuning.spinTurns, rested(.dizzy, tuning.dizzyCooldown, now) {
            play([(.dizzy, tuning.dizzyDuration)], rank: 1, now: now)
        } else if spinning < 1, script.first?.mood != .dizzy, reversals(since: now - tuning.shakeWindow) >= tuning.shakeReversals,
                  rested(.smug, tuning.smugCooldown, now) {
            // Going round also reverses on each axis: that is dizziness, not a shake.
            play([(.smug, tuning.smugDuration)], rank: 1, now: now)
        } else if script.isEmpty {
            if moved, wasAsleep {
                play([(.happy, tuning.happyDuration)], rank: 1, now: now)
            } else if travelled(since: now - tuning.flickWindow) >= tuning.flickDistance,
                      rested(.surprised, tuning.surpriseCooldown, now) {
                var beats: [(Mood, TimeInterval)] = [(.surprised, tuning.surpriseDuration)]
                if dice.chance(tuning.asideChance) { beats.append((.aside, tuning.asideDuration)) }
                play(beats, rank: 1, now: now)
            } else if let began = dwellStart, now - began >= tuning.shyDwell,
                      rested(.shy, tuning.shyCooldown, now) {
                play([(.shy, tuning.shyDuration)], rank: 1, now: now)
            } else if isCreepingUp(gap: gap, eyes: eyes, now: now), rested(.skeptical, tuning.skepticalCooldown, now) {
                play([(.skeptical, tuning.skepticalDuration)], rank: 1, now: now)
            } else if moved, gap > tuning.mischiefDistance {
                guard let due = nextMischief else {
                    nextMischief = now + dice.pick(in: tuning.mischiefEvery)
                    return
                }
                if now >= due {
                    nextMischief = now + dice.pick(in: tuning.mischiefEvery)
                    play([(dice.chance(0.5) ? .lazy : .contrary, tuning.mischiefDuration)], rank: 1, now: now)
                }
            }
        }
    }

    // MARK: Scripts

    /// Annoyed, then turning away, a glance to see if the user is still there, and away again.
    private var grudge: [(Mood, TimeInterval)] {
        [(.annoyed, tuning.annoyedDuration), (.sulking, tuning.sulkDuration),
         (.annoyed, tuning.glanceDuration), (.sulking, tuning.sulkDuration * 2 / 3)]
    }

    /// Starts the grudge, unless the last one is too recent. False when it did not start.
    private mutating func sulk(rank newRank: Int, now: TimeInterval) -> Bool {
        if let last = lastGrudge, now - last <= tuning.truce { return false }
        lastGrudge = now
        play(grudge, rank: newRank, now: now)
        return true
    }

    /// What a poke between the eyes gets. The streak picks the answer, so it keeps changing at any
    /// pace; only many pokes in a short while annoy.
    private mutating func answerPoke(now: TimeInterval) {
        let aside: (Mood, TimeInterval) = (.aside, tuning.asideDuration)
        if crossEntries.count >= tuning.annoyedAtPokes, sulk(rank: 2, now: now) {
            crossEntries.removeAll()
            return
        }
        // A grudge runs its course: poking them more does not make it longer.
        if script.first.map({ $0.mood == .annoyed || $0.mood == .sulking }) ?? false { return }
        switch (pokeStreak - tuning.crossCount) % 4 {
        case 0: play([(dice.chance(tuning.rareChance) ? .winking : .laughing, 0.9)], rank: 2, now: now)
        case 1: play([(.happy, 1.4)], rank: 2, now: now)
        case 2: play([(.crossEyed, 0.9), aside], rank: 2, now: now)
        default: play([(.skeptical, 1.4)], rank: 2, now: now)
        }
    }

    private mutating func play(_ beats: [(Mood, TimeInterval)], rank newRank: Int, now: TimeInterval) {
        var end = now
        script = beats.map { beat in
            end += beat.1
            return (beat.0, end)
        }
        rank = newRank
        held = .none
        if let first = beats.first { lastSeen[first.0] = now }
    }

    /// Keeps `mood` going a little longer. Call it every tick while its cause lasts.
    private mutating func hold(_ mood: Mood, as kind: Held, now: TimeInterval) {
        script = [(mood, now + 0.25)]
        rank = 3
        held = kind
    }

    /// Whether a held mood of this kind may start: not over another gesture's script.
    private func yields(to kind: Held) -> Bool {
        script.isEmpty || rank < 3 || held == kind
    }

    private func rested(_ mood: Mood, _ cooldown: TimeInterval, _ now: TimeInterval) -> Bool {
        guard let last = lastSeen[mood] else { return true }
        return now - last > cooldown
    }

    // MARK: Reading the pointer

    private mutating func noteCrossing(gap: CGFloat, now: TimeInterval) {
        if isCrossed {
            if gap > tuning.crossExit { isCrossed = false }
            return
        }
        guard gap < tuning.crossRadius else { return }
        isCrossed = true
        let again = crossEntries.last.map { now - $0 <= tuning.crossWindow } ?? false
        pokeStreak = again ? pokeStreak + 1 : 1
        crossEntries.removeAll { now - $0 > tuning.crossWindow }
        crossEntries.append(now)
        guard rank < 3 else { return }
        if pokeStreak >= tuning.crossCount { answerPoke(now: now) }
    }

    private mutating func noteCover(pointer: CGPoint, eyes: CGPoint, now: TimeInterval) {
        let onLeft = distance(pointer, CGPoint(x: eyes.x - tuning.eyeOffset, y: eyes.y)) < tuning.coverRadius
        let onRight = distance(pointer, CGPoint(x: eyes.x + tuning.eyeOffset, y: eyes.y)) < tuning.coverRadius
        guard onLeft || onRight else {
            cover = nil
            return
        }
        if cover?.left != onLeft { cover = (onLeft, now, dice.chance(tuning.rareChance)) }
    }

    private mutating func noteSwing(pointer: CGPoint, eyes: CGPoint, now: TimeInterval) {
        let dx = pointer.x - eyes.x
        guard abs(pointer.y - eyes.y) <= tuning.swingBand, abs(dx) <= 40 else {
            swingSide = 0
            swings.removeAll()
            return
        }
        swings.removeAll { now - $0 > 12 }
        let side = dx < -tuning.swingReach ? -1 : dx > tuning.swingReach ? 1 : 0
        guard side != 0, side != swingSide else { return }
        if swingSide != 0 {
            // A quick back-and-forth is a shake, not a pendulum.
            if let last = swings.last, now - last < tuning.swingPace { swings.removeAll() }
            if swings.isEmpty { swingIsLazy = dice.chance(tuning.rareChance) }
            swings.append(now)
        }
        swingSide = side
    }

    /// True when the pointer has just dashed up to the eyes and stopped on them.
    private func isStartling(gap: CGFloat, now: TimeInterval) -> Bool {
        gap < tuning.startleRange
            && travelled(since: now - tuning.startleWindow) >= tuning.startleDash
            && travelled(since: now - 0.07) <= 8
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
