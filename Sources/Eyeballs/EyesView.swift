import AppKit
import EyeballsKit

/// The eyes inside the menu bar button. Clicks pass through to the button.
final class EyesView: NSView {
    let geometry = EyeGeometry()
    private var offsets: (left: CGVector, right: CGVector) = (.zero, .zero)
    private var pose = EyePose.open

    /// The point between the two eyes, on screen.
    var centerOnScreen: CGPoint? {
        guard let window else { return nil }
        return window.convertPoint(toScreen: convert(CGPoint(x: bounds.midX, y: bounds.midY), to: nil))
    }

    /// Points the eyes at a place on screen with a pose. Returns false when nothing visible changed.
    @discardableResult
    func show(pointer: CGPoint, pose newPose: EyePose) -> Bool {
        guard let window else { return false }
        let centers = geometry.centers(in: bounds)
        let travel = geometry.travel(eyeScale: newPose.eyeScale, pupilScale: newPose.pupilScale)
        func aim(_ center: CGPoint) -> CGVector {
            let onScreen = window.convertPoint(toScreen: convert(center, to: nil))
            return Gaze.pupilOffset(eye: onScreen, pointer: pointer, travel: travel)
        }
        let new = (left: aim(centers.left), right: aim(centers.right))
        // Skip redraws too small to see.
        let moved = [new.left.dx - offsets.left.dx, new.left.dy - offsets.left.dy,
                     new.right.dx - offsets.right.dx, new.right.dy - offsets.right.dy]
            .contains { abs($0) > 0.02 }
        guard moved || newPose != pose else { return false }
        offsets = new
        pose = newPose
        needsDisplay = true
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        EyesRenderer.draw(in: bounds, geometry: geometry, offsets: offsets, pose: pose, darkBar: dark)
    }

    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
