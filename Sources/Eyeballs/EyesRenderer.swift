import AppKit
import EyeballsKit

/// Draws the two eyes. The menu bar view and the snapshots share it.
enum EyesRenderer {
    /// - Parameters:
    ///   - rect: area to center the eyes in, in the current context's points.
    ///   - offsets: each pupil's offset from its eye's center.
    ///   - poses: lids and sizes of each eye, with any blink already applied.
    ///   - darkBar: true on a dark menu bar, where a black outline would vanish.
    ///   - tears: a running clock, in seconds, while the eyes shed tears; nil otherwise.
    static func draw(
        in rect: CGRect, geometry: EyeGeometry, offsets: (left: CGVector, right: CGVector),
        poses: EyePoses = .open, darkBar: Bool, tears: TimeInterval? = nil
    ) {
        let centers = geometry.centers(in: rect)
        drawEye(at: centers.left, offset: offsets.left, inner: 1, geometry: geometry, pose: poses.left, darkBar: darkBar)
        drawEye(at: centers.right, offset: offsets.right, inner: -1, geometry: geometry, pose: poses.right, darkBar: darkBar)
        if let tears {
            drawTear(beside: centers.left, outer: -1, phase: tears * 1.3, geometry: geometry, pose: poses.left)
            drawTear(beside: centers.right, outer: 1, phase: tears * 1.3 + 0.5, geometry: geometry, pose: poses.right)
        }
    }

    /// One drop that runs down the outer side of an eye and fades, over and over.
    /// It is the only color in the drawing.
    ///
    /// - Parameters:
    ///   - outer: -1 when the outer side of this eye is to the left, +1 when it is to the right.
    ///   - phase: any growing number; each whole unit is one drop.
    private static func drawTear(beside center: CGPoint, outer: CGFloat, phase: Double, geometry: EyeGeometry, pose: EyePose) {
        let fall = CGFloat(phase - phase.rounded(.down))
        let radius = geometry.diameter * pose.eyeScale / 2
        let size: CGFloat = 1.15
        let drop = CGPoint(x: center.x + outer * (radius + 1.7), y: center.y + 1 - fall * (radius + 1))
        let path = NSBezierPath()
        path.move(to: CGPoint(x: drop.x, y: drop.y + size * 2.1))
        path.line(to: CGPoint(x: drop.x - size * 0.8, y: drop.y + size * 0.5))
        path.line(to: CGPoint(x: drop.x + size * 0.8, y: drop.y + size * 0.5))
        path.close()
        path.append(circle(drop, size))
        NSColor(calibratedRed: 0.3, green: 0.66, blue: 1, alpha: 1 - fall * fall).setFill()
        path.fill()
    }

    /// - Parameter inner: +1 when the nose side is to the right of this eye, -1 when it is to the left.
    private static func drawEye(
        at center: CGPoint, offset: CGVector, inner: CGFloat,
        geometry: EyeGeometry, pose: EyePose, darkBar: Bool
    ) {
        let radius = geometry.diameter * pose.eyeScale / 2
        let stroke = geometry.stroke
        let height = radius * 2
        // Lid edges, measured from just outside the circle so an open eye is not clipped.
        // When the two lids add up to 1 they leave one stroke between them: a shut eye is a thin line.
        let lower = center.y - radius - stroke + pose.lowerLid * (height + stroke)
        let upper = center.y + radius + stroke - pose.upperLid * (height + stroke)
        let reach = radius + 1
        // A frown lowers the inner end of the upper lid; a shut eye keeps the outline's thickness.
        func upperEdge(at side: CGFloat) -> CGFloat {
            max(upper - pose.slant * inner * side * reach, lower + stroke)
        }
        func opening(inset: CGFloat) -> NSBezierPath {
            let path = NSBezierPath()
            path.move(to: CGPoint(x: center.x - reach, y: lower + inset))
            // A smile lifts the middle of the lower lid. The control point sits at twice the rise.
            path.curve(to: CGPoint(x: center.x + reach, y: lower + inset),
                       controlPoint: CGPoint(x: center.x, y: lower + inset + pose.cheek * height * 2))
            path.line(to: CGPoint(x: center.x + reach, y: upperEdge(at: 1) - inset))
            path.line(to: CGPoint(x: center.x - reach, y: upperEdge(at: -1) - inset))
            path.close()
            return path
        }

        // The outline color fills the opening; the white of the eye goes one stroke inside it.
        NSGraphicsContext.saveGraphicsState()
        opening(inset: 0).addClip()
        NSColor(white: darkBar ? 0.72 : 0, alpha: 1).setFill()
        circle(center, radius).fill()
        NSGraphicsContext.restoreGraphicsState()

        guard upperEdge(at: 1) - lower > stroke * 2 || upperEdge(at: -1) - lower > stroke * 2 else { return }
        NSGraphicsContext.saveGraphicsState()
        opening(inset: stroke).addClip()
        NSColor.white.setFill()
        circle(center, radius - stroke).fill()

        let pupilRadius = geometry.pupilDiameter * pose.pupilScale / 2
        let pupil = CGPoint(x: center.x + offset.dx, y: center.y + offset.dy)
        NSColor.black.setFill()
        circle(pupil, pupilRadius).fill()
        // The glint sits up and to the right of the pupil, as in the reference drawing.
        NSColor.white.setFill()
        circle(CGPoint(x: pupil.x + pupilRadius * 0.38, y: pupil.y + pupilRadius * 0.36), pupilRadius * 0.3).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}
