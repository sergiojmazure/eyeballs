import CoreGraphics
import Foundation

/// How often the app should look at the pointer. Waking up and redrawing cost far more than
/// deciding what to draw, so the eyes only run at the full rate while something moves fast
/// enough to need it.
public struct Pace: Sendable {
    public enum Rate: Double, Sendable {
        /// Animations, and a pupil on the move.
        case full = 60
        /// The pupil drifts, or stopped a moment ago.
        case easy = 30
        /// Nothing has changed for a couple of seconds.
        case rest = 8
        /// The eyes are asleep: the pointer has been still for minutes, and the screen may be off.
        case doze = 2

        public var interval: TimeInterval { 1 / rawValue }
    }

    public static let easeAfter: TimeInterval = 0.15
    public static let restAfter: TimeInterval = 2
    public static let dozeAfter: TimeInterval = 10
    /// A pupil that moves this many points between two `easy` ticks needs the full rate.
    public static let quickStep: CGFloat = 0.15

    public private(set) var rate = Rate.full
    private var lastChange = -TimeInterval.infinity
    private var lastBusy = -TimeInterval.infinity
    private var wasRedrawn = false

    public init() {}

    /// The user did something to the eyes: react at the full rate from the next tick.
    public mutating func wake(now: TimeInterval) {
        rate = .full
        lastChange = now
        lastBusy = now
    }

    /// Settles the rate after a tick.
    ///
    /// - Parameters:
    ///   - step: how far the pupils moved, in points, or nil when nothing was redrawn.
    ///   - animating: lids, tears or a shake are in progress, whatever the pointer does.
    ///   - asleep: whether the eyes are asleep.
    ///   - now: a clock in seconds that never goes backward.
    public mutating func note(step: CGFloat?, animating: Bool, asleep: Bool, now: TimeInterval) {
        let redrawn = step != nil
        let busy: Bool = switch rate {
        case .full: redrawn && wasRedrawn
        case .easy: (step ?? 0) >= Self.quickStep
        case .rest, .doze: redrawn
        }
        wasRedrawn = redrawn
        if animating || redrawn { lastChange = now }
        if animating || busy {
            lastBusy = now
            rate = .full
        } else if asleep, now - lastChange > Self.dozeAfter {
            rate = .doze
        } else if now - lastChange > Self.restAfter {
            rate = .rest
        } else if now - lastBusy > Self.easeAfter {
            rate = .easy
        }
    }
}
