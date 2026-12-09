import CoreGraphics
import Foundation

/// Sizes of one eye, in points. Proportions come from docs/reference/ojos.jpg.
public struct EyeGeometry: Sendable, Equatable {
    public var diameter: CGFloat
    public var stroke: CGFloat
    public var pupilDiameter: CGFloat
    /// Space between the two eyes.
    public var gap: CGFloat

    public init(diameter: CGFloat = 17, stroke: CGFloat = 1.5, pupilDiameter: CGFloat = 6.6, gap: CGFloat = 2) {
        self.diameter = diameter
        self.stroke = stroke
        self.pupilDiameter = pupilDiameter
        self.gap = gap
    }

    /// Width of both eyes side by side.
    public var width: CGFloat { diameter * 2 + gap }

    /// How far the pupil's center can move from the eye's center and stay inside the outline.
    public var travel: CGFloat { travel(eyeScale: 1, pupilScale: 1) }

    /// The same for an eye and a pupil drawn larger or smaller than normal.
    public func travel(eyeScale: CGFloat, pupilScale: CGFloat) -> CGFloat {
        max(0, diameter * eyeScale / 2 - stroke - pupilDiameter * pupilScale / 2 - 0.3)
    }

    /// Centers of the left and right eye, centered in `rect`.
    public func centers(in rect: CGRect) -> (left: CGPoint, right: CGPoint) {
        let half = (diameter + gap) / 2
        return (CGPoint(x: rect.midX - half, y: rect.midY), CGPoint(x: rect.midX + half, y: rect.midY))
    }
}

public enum Gaze {
    /// Where one pupil sits, as an offset from its eye's center.
    ///
    /// Each eye aims on its own, so the two converge when the pointer is near
    /// and look almost parallel when it is far. The pupil also moves farther
    /// out the farther the pointer is, as if the pointer hovered on a plane
    /// `depth` points in front of the eye: that is what gives the sense of
    /// distance. Inside the eye, the pupil sits on the pointer.
    ///
    /// - Parameters:
    ///   - eye: the eye's center.
    ///   - pointer: the pointer, in the same coordinates as `eye`.
    ///   - travel: the farthest the pupil may move from the center.
    ///   - depth: distance at which the pupil reaches most of its travel.
    ///   - nearShare: share of the travel used as soon as the pointer leaves the eye.
    public static func pupilOffset(
        eye: CGPoint, pointer: CGPoint, travel: CGFloat,
        depth: CGFloat = 400, nearShare: CGFloat = 0.55
    ) -> CGVector {
        let dx = pointer.x - eye.x
        let dy = pointer.y - eye.y
        let distance = (dx * dx + dy * dy).squareRoot()
        guard distance > 0, travel > 0 else { return .zero }
        let far = distance / (distance * distance + depth * depth).squareRoot()
        let reach = min(distance, travel * (nearShare + (1 - nearShare) * far))
        return CGVector(dx: dx / distance * reach, dy: dy / distance * reach)
    }
}
