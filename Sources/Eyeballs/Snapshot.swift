import AppKit
import EyeballsKit

/// APP_SNAPSHOT=<folder>: writes ojos-claro.png and ojos-oscuro.png, a sheet
/// of the eyes looking at pointers in different places and in every
/// expression, then quits.
enum Snapshot {
    private static let down = CGVector(dx: -120, dy: -400)
    private static let poses: [(String, EyePose)] = [
        ("parpadeo 50 %", EyePose.open.blinking(0.5)), ("parpadeo 100 %", EyePose.open.blinking(1)),
        ("asombro", Mood.surprised.pose), ("enfado", Mood.annoyed.pose),
        ("suficiencia", Mood.smug.pose), ("sueño", Mood.drowsy.pose),
        ("sueño + parpadeo", Mood.drowsy.pose.blinking(0.6)), ("dormido", Mood.asleep.pose),
        ("enfado, bizco", Mood.annoyed.pose), ("asombro, lejos", Mood.surprised.pose),
        ("suficiencia, arriba", Mood.smug.pose), ("enfado, derecha", Mood.annoyed.pose),
    ]
    private static let poseTargets: [Int: CGVector] = [
        8: CGVector(dx: 0, dy: -14), 9: CGVector(dx: 900, dy: -300),
        10: CGVector(dx: 100, dy: 500), 11: CGVector(dx: 600, dy: -60),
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
        let all: [(String, CGVector, EyePose)] = cases.map { ($0.0, $0.1, EyePose.open) }
            + poses.enumerated().map { ($1.0, poseTargets[$0] ?? down, $1.1) }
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
            let travel = geometry.travel(eyeScale: item.2.eyeScale, pupilScale: item.2.pupilScale)
            let offsets = (
                left: Gaze.pupilOffset(eye: centers.left, pointer: pointer, travel: travel),
                right: Gaze.pupilOffset(eye: centers.right, pointer: pointer, travel: travel))
            EyesRenderer.draw(in: eyesRect, geometry: geometry, offsets: offsets, pose: item.2, darkBar: dark)
            let label = NSAttributedString(string: item.0, attributes: [.font: NSFont.systemFont(ofSize: 5), .foregroundColor: ink])
            label.draw(at: CGPoint(x: frame.midX - label.size().width / 2, y: frame.minY + 2))
        }
        NSGraphicsContext.current = nil
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
