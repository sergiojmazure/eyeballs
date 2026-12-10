import AppKit
import EyeballsKit

/// The eyes inside the menu bar button. It takes the clicks, the scroll wheel and drags itself:
/// a click plays with the eyes, and the menu opens some other way.
final class EyesView: NSView {
    let geometry = EyeGeometry()
    /// A plain click.
    var onTap: (() -> Void)?
    /// A right click, a Control-click or a long press.
    var onMenu: (() -> Void)?
    /// The scroll wheel turned over the eyes.
    var onTickle: (() -> Void)?
    /// Something is being dragged over the eyes (true) or stopped being (false).
    var onTempt: ((Bool) -> Void)?
    /// How long a press must last to open the menu instead of counting as a click.
    static let longPress: TimeInterval = 0.45

    private var offsets: (left: CGVector, right: CGVector) = (.zero, .zero)
    private var poses = EyePoses.open
    private var lift: CGFloat = 0
    private var tears: TimeInterval?

    override init(frame: NSRect) {
        super.init(frame: frame)
        // The eyes take nothing that is dropped on them. They only watch it go by.
        registerForDraggedTypes([.fileURL, .URL, .string, .tiff, .png, .pdf])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    /// The point between the two eyes, on screen.
    var centerOnScreen: CGPoint? {
        guard let window else { return nil }
        return window.convertPoint(toScreen: convert(CGPoint(x: bounds.midX, y: bounds.midY), to: nil))
    }

    /// The view's frame on screen.
    var frameOnScreen: CGRect? {
        guard let window else { return nil }
        return window.convertToScreen(convert(bounds, to: nil))
    }

    /// Points the eyes at a place on screen with a pose. Returns false when nothing visible changed.
    ///
    /// - Parameters:
    ///   - style: where a mood sends the pupils instead of the pointer.
    ///   - styleAmount: 0 follows the pointer, 1 follows `style` fully.
    ///   - styleElapsed: seconds since `style` began.
    ///   - lift: how far up the eyes sit right now, for the shake of laughter.
    ///   - tears: a running clock while the eyes shed tears, nil otherwise.
    @discardableResult
    func show(
        pointer: CGPoint, poses newPoses: EyePoses,
        style: GazeStyle = .follow, styleAmount: CGFloat = 0, styleElapsed: TimeInterval = 0,
        lift newLift: CGFloat = 0, tears newTears: TimeInterval? = nil
    ) -> Bool {
        guard let window else { return false }
        let centers = geometry.centers(in: bounds)
        func aim(_ center: CGPoint, _ pose: EyePose, isLeft: Bool) -> CGVector {
            let travel = geometry.travel(eyeScale: pose.eyeScale, pupilScale: pose.pupilScale)
            let onScreen = window.convertPoint(toScreen: convert(center, to: nil))
            let follow = Gaze.pupilOffset(eye: onScreen, pointer: pointer, travel: travel)
            guard styleAmount > 0 else { return follow }
            let styled = Gaze.styledOffset(style, isLeft: isLeft, elapsed: styleElapsed, travel: travel, follow: follow)
            return CGVector(dx: follow.dx + (styled.dx - follow.dx) * styleAmount,
                            dy: follow.dy + (styled.dy - follow.dy) * styleAmount)
        }
        let new = (left: aim(centers.left, newPoses.left, isLeft: true),
                   right: aim(centers.right, newPoses.right, isLeft: false))
        // Skip redraws too small to see.
        let moved = [new.left.dx - offsets.left.dx, new.left.dy - offsets.left.dy,
                     new.right.dx - offsets.right.dx, new.right.dy - offsets.right.dy, newLift - lift]
            .contains { abs($0) > 0.02 }
        guard moved || newPoses != poses || newTears != tears else { return false }
        offsets = new
        poses = newPoses
        lift = newLift
        tears = newTears
        needsDisplay = true
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        EyesRenderer.draw(
            in: bounds.offsetBy(dx: 0, dy: lift), geometry: geometry, offsets: offsets, poses: poses,
            darkBar: dark, tears: tears)
    }

    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }

    // MARK: Gestures

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        // Command-drag moves the item along the menu bar: that belongs to the button underneath.
        if event.modifierFlags.contains(.command) {
            super.mouseDown(with: event)
        } else if event.modifierFlags.contains(.control) {
            onMenu?()
        } else if window?.nextEvent(
            matching: [.leftMouseUp], until: Date(timeIntervalSinceNow: Self.longPress),
            inMode: .eventTracking, dequeue: true) == nil {
            // Still down after a moment: a long press.
            onMenu?()
        } else {
            onTap?()
        }
    }

    override func rightMouseDown(with event: NSEvent) { onMenu?() }

    override func scrollWheel(with event: NSEvent) {
        if event.scrollingDeltaX != 0 || event.scrollingDeltaY != 0 { onTickle?() }
    }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        onTempt?(true)
        return []
    }

    override func draggingExited(_ sender: (any NSDraggingInfo)?) { onTempt?(false) }
    override func draggingEnded(_ sender: any NSDraggingInfo) { onTempt?(false) }
}
