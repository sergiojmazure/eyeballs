import AppKit
import EyeballsKit

/// Draws the two eyes. The menu bar view and the snapshots share it.
enum EyesRenderer {
    /// - Parameters:
    ///   - rect: area to center the eyes in, in the current context's points.
    ///   - offsets: each pupil's offset from its eye's center.
    ///   - darkBar: true on a dark menu bar, where a black outline would vanish.
    static func draw(in rect: CGRect, geometry: EyeGeometry, offsets: (left: CGVector, right: CGVector), darkBar: Bool) {
        let centers = geometry.centers(in: rect)
        drawEye(at: centers.left, offset: offsets.left, geometry: geometry, darkBar: darkBar)
        drawEye(at: centers.right, offset: offsets.right, geometry: geometry, darkBar: darkBar)
    }

    private static func drawEye(at center: CGPoint, offset: CGVector, geometry: EyeGeometry, darkBar: Bool) {
        let radius = geometry.diameter / 2
        // On a dark bar the white of the eye fills the whole circle, so the eye keeps its size.
        let outline = NSColor(white: darkBar ? 0.72 : 0, alpha: 1)
        outline.setFill()
        circle(center, radius).fill()
        NSColor.white.setFill()
        circle(center, radius - geometry.stroke).fill()

        let pupilRadius = geometry.pupilDiameter / 2
        let pupil = CGPoint(x: center.x + offset.dx, y: center.y + offset.dy)
        NSColor.black.setFill()
        circle(pupil, pupilRadius).fill()
        // The glint sits up and to the right of the pupil, as in the reference drawing.
        NSColor.white.setFill()
        circle(CGPoint(x: pupil.x + pupilRadius * 0.38, y: pupil.y + pupilRadius * 0.36), pupilRadius * 0.3).fill()
    }

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}
