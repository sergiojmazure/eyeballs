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
    /// The smallest move, in points, worth a redraw.
    private static let visibleStep: CGFloat = 0.05

    private var offsets: (left: CGVector, right: CGVector) = (.zero, .zero)
    private var poses = EyePoses.open
    private var lift: CGFloat = 0
    private var tears: TimeInterval?
    private var leftPupil = PupilEase()
    private var rightPupil = PupilEase()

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

    /// Whether the pupils are still on their way from one gaze style to another.
    var isEasing: Bool { leftPupil.isEasing || rightPupil.isEasing }

    /// Points the eyes at a place on screen with a pose.
    ///
    /// - Parameters:
    ///   - style: where a mood sends the pupils instead of the pointer.
    ///   - styleElapsed: seconds since `style` began.
    ///   - dt: seconds since the last call.
    ///   - lift: how far up the eyes sit right now, for the shake of laughter.
    ///   - tears: a running clock while the eyes shed tears, nil otherwise.
    /// - Returns: how far the drawing moved, in points, or nil when it did not need a redraw.
    func show(
        pointer: CGPoint, poses newPoses: EyePoses,
        style: GazeStyle, styleElapsed: TimeInterval, dt: TimeInterval,
        lift newLift: CGFloat, tears newTears: TimeInterval?
    ) -> CGFloat? {
        guard let window else { return nil }
        let centers = geometry.centers(in: bounds)
        func aim(_ center: CGPoint, _ pose: EyePose, isLeft: Bool, ease: inout PupilEase) -> CGVector {
            let travel = geometry.travel(eyeScale: pose.eyeScale, pupilScale: pose.pupilScale)
            let onScreen = window.convertPoint(toScreen: convert(center, to: nil))
            let follow = Gaze.pupilOffset(eye: onScreen, pointer: pointer, travel: travel)
            let target = style == .follow ? follow
                : Gaze.styledOffset(style, isLeft: isLeft, elapsed: styleElapsed, travel: travel, follow: follow)
            return ease.offset(toward: target, style: style, travel: travel, dt: dt)
        }
        let new = (left: aim(centers.left, newPoses.left, isLeft: true, ease: &leftPupil),
                   right: aim(centers.right, newPoses.right, isLeft: false, ease: &rightPupil))
        let step = max(abs(new.left.dx - offsets.left.dx), abs(new.left.dy - offsets.left.dy),
                       abs(new.right.dx - offsets.right.dx), abs(new.right.dy - offsets.right.dy), abs(newLift - lift))
        // Skip redraws too small to see: a tenth of a pixel on a Retina screen. Each one also makes
        // the system redraw the menu bar button and its copies on other screens.
        guard step > Self.visibleStep || newPoses != poses || newTears != tears else { return nil }
        offsets = new
        poses = newPoses
        lift = newLift
        tears = newTears
        needsDisplay = true
        return step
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
