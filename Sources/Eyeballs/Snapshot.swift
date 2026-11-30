import AppKit
import EyeballsKit

/// APP_SNAPSHOT=<folder>: writes ojos-claro.png and ojos-oscuro.png, a sheet
/// of the eyes looking at pointers in different places, then quits.
enum Snapshot {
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
        let rows = (cases.count + columns - 1) / columns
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
        for (index, item) in cases.enumerated() {
            let column = index % columns, row = index / columns
            let frame = CGRect(x: CGFloat(column) * cell.width,
                               y: size.height - strip - CGFloat(row + 1) * cell.height,
                               width: cell.width, height: cell.height)
            let eyesRect = frame.insetBy(dx: 0, dy: 6).offsetBy(dx: 0, dy: 4)
            let centers = geometry.centers(in: eyesRect)
            let pointer = CGPoint(x: eyesRect.midX + item.1.dx, y: eyesRect.midY + item.1.dy)
            let offsets = (
                left: Gaze.pupilOffset(eye: centers.left, pointer: pointer, travel: geometry.travel),
                right: Gaze.pupilOffset(eye: centers.right, pointer: pointer, travel: geometry.travel))
            EyesRenderer.draw(in: eyesRect, geometry: geometry, offsets: offsets, darkBar: dark)
            let label = NSAttributedString(string: item.0, attributes: [.font: NSFont.systemFont(ofSize: 5), .foregroundColor: ink])
            label.draw(at: CGPoint(x: frame.midX - label.size().width / 2, y: frame.minY + 2))
        }
        NSGraphicsContext.current = nil
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
