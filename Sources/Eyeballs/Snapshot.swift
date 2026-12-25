import AppKit
import EyeballsKit

/// APP_SNAPSHOT=<folder>: writes ojos-claro.png and ojos-oscuro.png, a sheet
/// of the eyes looking at pointers in different places and in every
/// expression, and the About window as acerca-claro.png and acerca-oscuro.png
/// (with a new version waiting in acerca-nueva.png), then quits.
enum Snapshot {
    private static let down = CGVector(dx: -120, dy: -400)
    private static let onLeftEye = CGVector(dx: -9.5, dy: 0)
    private static let onRightEye = CGVector(dx: 9.5, dy: 0)

    /// One drawing on the sheet: where the pointer is, and what the eyes are doing about it.
    private struct Cell {
        var label: String
        var target: CGVector
        var poses: EyePoses
        var style = GazeStyle.follow
        var elapsed: TimeInterval = 0
        var tears: TimeInterval?

        init(_ label: String, at target: CGVector, poses: EyePoses = .open) {
            self.label = label
            self.target = target
            self.poses = poses
        }

        /// A mood as the app shows it, at `elapsed` seconds into it.
        init(_ label: String, _ mood: Mood, at target: CGVector = Snapshot.down, elapsed: TimeInterval = 0) {
            self.init(label, at: target, poses: mood.poses)
            style = mood.gaze
            self.elapsed = elapsed
            tears = mood.sheddingTears ? elapsed : nil
        }
    }

    private static let moods: [Cell] = [
        Cell("parpadeo 50 %", at: down, poses: EyePoses.open.blinking(0.5)),
        Cell("parpadeo 100 %", at: down, poses: EyePoses.open.blinking(1)),
        Cell("asombro", .surprised), Cell("enfado", .annoyed), Cell("suficiencia", .smug), Cell("sueño", .drowsy),
        Cell("dormido", .asleep), Cell("guiño", .winking, at: CGVector(dx: 0, dy: -14)),
        Cell("alegría", .happy), Cell("timidez", .shy, at: .zero),
        Cell("escepticismo", .skeptical, at: CGVector(dx: -60, dy: -30)),
        Cell("mareo", .dizzy, elapsed: 0.1), Cell("mareo, después", .dizzy, elapsed: 0.35),
        // Play: what the user does on the eyes themselves.
        Cell("susto", .flinching, at: .zero), Cell("un ojo comprueba", .peekingOne, at: CGVector(dx: -40, dy: -30)),
        Cell("guiño, el otro", .winkingLeft, at: CGVector(dx: 0, dy: -14)),
        Cell("rencor", .sulking, at: CGVector(dx: 200, dy: -100)), Cell("rencor, al otro lado", .sulking, at: CGVector(dx: -200, dy: -100)),
        Cell("risa", .laughing, at: .zero), Cell("llanto de risa", .crying, at: .zero, elapsed: 0.3),
        Cell("llanto, después", .crying, at: .zero, elapsed: 0.65), Cell("aguanta la risa", .straining, at: .zero),
        Cell("tapado el izq.", .coveredLeft, at: onLeftEye), Cell("tapado el der.", .coveredRight, at: onRightEye),
        Cell("se asoma", .peepingLeft, at: onLeftEye), Cell("resignados", .resigned, at: onLeftEye),
        Cell("bizcos", .crossEyed, at: .zero), Cell("tentados", .greedy, at: CGVector(dx: 6, dy: -3)),
        Cell("pena", .longing, at: CGVector(dx: -300, dy: -200)), Cell("hipnotizados", .entranced, at: onRightEye),
        Cell("le miran", .attentive, at: CGVector(dx: -60, dy: -40)), Cell("incrédulos", .incredulous, at: CGVector(dx: -60, dy: -40)),
        Cell("a cámara", .aside, at: CGVector(dx: 0, dy: -10)), Cell("un ojo se queda", .lazy, at: CGVector(dx: -500, dy: -300)),
        Cell("miran al revés", .contrary, at: CGVector(dx: -500, dy: -300)),
    ]

    private static let cases: [(String, CGVector)] = [
        ("izquierda", CGVector(dx: -600, dy: 0)), ("abajo izq.", CGVector(dx: -500, dy: -500)),
        ("abajo", CGVector(dx: 0, dy: -600)), ("abajo der.", CGVector(dx: 500, dy: -500)),
        ("derecha", CGVector(dx: 600, dy: 0)), ("arriba", CGVector(dx: 0, dy: 600)),
        ("entre los ojos", CGVector(dx: 0, dy: 0)), ("cerca: 14 pt", CGVector(dx: 0, dy: -14)),
        ("60 pt", CGVector(dx: 0, dy: -60)), ("250 pt", CGVector(dx: 0, dy: -250)),
        ("1.000 pt", CGVector(dx: 0, dy: -1000)), ("sobre el izq.", CGVector(dx: -9.5, dy: 0)),
    ]

    static func run(folder: String) {
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        write(dark: false, to: folder + "/ojos-claro.png")
        write(dark: true, to: folder + "/ojos-oscuro.png")
        writeAbout(.aqua, to: folder + "/acerca-claro.png")
        writeAbout(.darkAqua, to: folder + "/acerca-oscuro.png")
        writeAbout(.aqua, available: "0.6", to: folder + "/acerca-nueva.png")
    }

    private static func writeAbout(_ appearance: NSAppearance.Name, available: String? = nil, to path: String) {
        // The window asks the app for its icon, so there has to be one.
        NSApplication.shared.appearance = NSAppearance(named: appearance)
        let window = AboutWindow(updater: Updater(available: available))
        window.backgroundColor = .windowBackgroundColor
        guard let view = window.contentView?.superview else { return }
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    private static func write(dark: Bool, to path: String) {
        let geometry = EyeGeometry()
        let scale: CGFloat = 6, columns = 6
        let cell = CGSize(width: 60, height: 44)
        let all = cases.map { Cell($0.0, at: $0.1) } + moods
        let rows = (all.count + columns - 1) / columns
        let strip: CGFloat = 0
        let size = CGSize(width: cell.width * CGFloat(columns), height: cell.height * CGFloat(rows) + strip)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        // Set the point size first: the context takes its scale from it.
        rep.size = size
        guard let context = NSGraphicsContext(bitmapImageRep: rep) else { return }
        NSGraphicsContext.current = context
        NSColor(white: dark ? 0.14 : 0.93, alpha: 1).setFill()
        CGRect(origin: .zero, size: size).fill()

        let ink = NSColor(white: dark ? 0.85 : 0.2, alpha: 1)
        for (index, item) in all.enumerated() {
            let column = index % columns, row = index / columns
            let frame = CGRect(x: CGFloat(column) * cell.width,
                               y: size.height - strip - CGFloat(row + 1) * cell.height,
                               width: cell.width, height: cell.height)
            let eyesRect = frame.insetBy(dx: 0, dy: 6).offsetBy(dx: 0, dy: 4)
            let centers = geometry.centers(in: eyesRect)
            let pointer = CGPoint(x: eyesRect.midX + item.target.dx, y: eyesRect.midY + item.target.dy)
            func aim(_ center: CGPoint, _ pose: EyePose, isLeft: Bool) -> CGVector {
                let travel = geometry.travel(eyeScale: pose.eyeScale, pupilScale: pose.pupilScale)
                let follow = Gaze.pupilOffset(eye: center, pointer: pointer, travel: travel)
                guard item.style != .follow else { return follow }
                return Gaze.styledOffset(item.style, isLeft: isLeft, elapsed: item.elapsed, travel: travel, follow: follow)
            }
            let offsets = (left: aim(centers.left, item.poses.left, isLeft: true),
                           right: aim(centers.right, item.poses.right, isLeft: false))
            EyesRenderer.draw(in: eyesRect, geometry: geometry, offsets: offsets, poses: item.poses, darkBar: dark, tears: item.tears)
            let label = NSAttributedString(string: item.label, attributes: [.font: NSFont.systemFont(ofSize: 5), .foregroundColor: ink])
            label.draw(at: CGPoint(x: frame.midX - label.size().width / 2, y: frame.minY + 2))
        }
        NSGraphicsContext.current = nil
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
