import AppKit
import EyeballsKit

/// The eyes inside the menu bar button. Clicks pass through to the button.
final class EyesView: NSView {
    let geometry = EyeGeometry()
    private var offsets: (left: CGVector, right: CGVector) = (.zero, .zero)

    /// Points the eyes at a place on screen. Returns false when nothing changed.
    @discardableResult
    func look(at pointer: CGPoint) -> Bool {
        guard let window else { return false }
        let centers = geometry.centers(in: bounds)
        func aim(_ center: CGPoint) -> CGVector {
            let onScreen = window.convertPoint(toScreen: convert(center, to: nil))
            return Gaze.pupilOffset(eye: onScreen, pointer: pointer, travel: geometry.travel)
        }
        let new = (left: aim(centers.left), right: aim(centers.right))
        // Skip redraws too small to see.
        let moved = [new.left.dx - offsets.left.dx, new.left.dy - offsets.left.dy,
                     new.right.dx - offsets.right.dx, new.right.dy - offsets.right.dy]
            .contains { abs($0) > 0.02 }
        guard moved else { return false }
        offsets = new
        needsDisplay = true
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        EyesRenderer.draw(in: bounds, geometry: geometry, offsets: offsets, darkBar: dark)
    }

    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
