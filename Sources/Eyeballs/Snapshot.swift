import AppKit
import EyeballsKit

/// APP_SNAPSHOT=<folder>: writes ojos-claro.png and ojos-oscuro.png, a sheet
/// of the eyes looking at pointers in different places and in every
/// expression, then quits.
enum Snapshot {
    private static let down = CGVector(dx: -120, dy: -400)
    /// Label, poses, and for moods that move the pupils themselves, the style and its moment.
    private static let poses: [(String, EyePoses, GazeStyle, TimeInterval)] = [
        ("parpadeo 50 %", EyePoses.open.blinking(0.5), .follow, 0), ("parpadeo 100 %", EyePoses.open.blinking(1), .follow, 0),
        ("asombro", Mood.surprised.poses, .follow, 0), ("enfado", Mood.annoyed.poses, .follow, 0),
        ("suficiencia", Mood.smug.poses, .follow, 0), ("sueño", Mood.drowsy.poses, .follow, 0),
        ("dormido", Mood.asleep.poses, .follow, 0), ("guiño", Mood.winking.poses, .follow, 0),
        ("alegría", Mood.happy.poses, .ahead, 0), ("timidez", Mood.shy.poses, .away, 0),
        ("escepticismo", Mood.skeptical.poses, .follow, 0), ("mareo", Mood.dizzy.poses, .spin, 0.1),
        ("mareo, después", Mood.dizzy.poses, .spin, 0.35), ("alegría + parpadeo", Mood.happy.poses.blinking(0.5), .ahead, 0),
    ]
    private static let poseTargets: [Int: CGVector] = [
        7: CGVector(dx: 0, dy: -14), 8: CGVector(dx: -300, dy: -200), 9: CGVector(dx: 0, dy: 0),
        10: CGVector(dx: -60, dy: -30),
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
    }

    private static func write(dark: Bool, to path: String) {
        let geometry = EyeGeometry()
        let scale: CGFloat = 6, columns = 6
        let cell = CGSize(width: 60, height: 44)
        let all: [(String, CGVector, EyePoses, GazeStyle, TimeInterval)] = cases.map { ($0.0, $0.1, .open, .follow, 0) }
            + poses.enumerated().map { ($1.0, poseTargets[$0] ?? down, $1.1, $1.2, $1.3) }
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
            let pointer = CGPoint(x: eyesRect.midX + item.1.dx, y: eyesRect.midY + item.1.dy)
            func aim(_ center: CGPoint, _ pose: EyePose, isLeft: Bool) -> CGVector {
                let travel = geometry.travel(eyeScale: pose.eyeScale, pupilScale: pose.pupilScale)
                if item.3 != .follow { return Gaze.styledOffset(item.3, isLeft: isLeft, elapsed: item.4, travel: travel) }
                return Gaze.pupilOffset(eye: center, pointer: pointer, travel: travel)
            }
            let offsets = (left: aim(centers.left, item.2.left, isLeft: true), right: aim(centers.right, item.2.right, isLeft: false))
            EyesRenderer.draw(in: eyesRect, geometry: geometry, offsets: offsets, poses: item.2, darkBar: dark)
            let label = NSAttributedString(string: item.0, attributes: [.font: NSFont.systemFont(ofSize: 5), .foregroundColor: ink])
            label.draw(at: CGPoint(x: frame.midX - label.size().width / 2, y: frame.minY + 2))
        }
        NSGraphicsContext.current = nil
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
