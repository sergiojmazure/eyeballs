import AppKit
import EyeballsKit

/// The eyes inside the menu bar button. Clicks pass through to the button.
final class EyesView: NSView {
    let geometry = EyeGeometry()
    private var offsets: (left: CGVector, right: CGVector) = (.zero, .zero)
    private var poses = EyePoses.open

    /// The point between the two eyes, on screen.
    var centerOnScreen: CGPoint? {
        guard let window else { return nil }
        return window.convertPoint(toScreen: convert(CGPoint(x: bounds.midX, y: bounds.midY), to: nil))
    }

    /// Points the eyes at a place on screen with a pose. Returns false when nothing visible changed.
    ///
    /// - Parameters:
    ///   - style: where a mood sends the pupils instead of the pointer.
    ///   - styleAmount: 0 follows the pointer, 1 follows `style` fully.
    ///   - styleElapsed: seconds since `style` began.
    @discardableResult
    func show(
        pointer: CGPoint, poses newPoses: EyePoses,
        style: GazeStyle = .follow, styleAmount: CGFloat = 0, styleElapsed: TimeInterval = 0
    ) -> Bool {
        guard let window else { return false }
        let centers = geometry.centers(in: bounds)
        func aim(_ center: CGPoint, _ pose: EyePose, isLeft: Bool) -> CGVector {
            let travel = geometry.travel(eyeScale: pose.eyeScale, pupilScale: pose.pupilScale)
            let onScreen = window.convertPoint(toScreen: convert(center, to: nil))
            let follow = Gaze.pupilOffset(eye: onScreen, pointer: pointer, travel: travel)
            guard styleAmount > 0 else { return follow }
            let styled = Gaze.styledOffset(style, isLeft: isLeft, elapsed: styleElapsed, travel: travel)
            return CGVector(dx: follow.dx + (styled.dx - follow.dx) * styleAmount,
                            dy: follow.dy + (styled.dy - follow.dy) * styleAmount)
        }
        let new = (left: aim(centers.left, newPoses.left, isLeft: true),
                   right: aim(centers.right, newPoses.right, isLeft: false))
        // Skip redraws too small to see.
        let moved = [new.left.dx - offsets.left.dx, new.left.dy - offsets.left.dy,
                     new.right.dx - offsets.right.dx, new.right.dy - offsets.right.dy]
            .contains { abs($0) > 0.02 }
        guard moved || newPoses != poses else { return false }
        offsets = new
        poses = newPoses
        needsDisplay = true
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        EyesRenderer.draw(in: bounds, geometry: geometry, offsets: offsets, poses: poses, darkBar: dark)
    }

    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
