import CoreGraphics
import Foundation
import Testing
@testable import EyeballsKit

private let geometry = EyeGeometry()
private let eyes = geometry.centers(in: CGRect(x: 1000, y: 900, width: 44, height: 24))

private func offset(_ eye: CGPoint, _ pointer: CGPoint) -> CGVector {
    Gaze.pupilOffset(eye: eye, pointer: pointer, travel: geometry.travel)
}

private func length(_ v: CGVector) -> CGFloat { (v.dx * v.dx + v.dy * v.dy).squareRoot() }
private func degrees(_ v: CGVector) -> CGFloat { atan2(v.dy, v.dx) * 180 / .pi }

@Test func pupilMovesTowardThePointer() {
    let eye = eyes.left
    #expect(offset(eye, CGPoint(x: eye.x - 300, y: eye.y)).dx < 0)
    #expect(offset(eye, CGPoint(x: eye.x, y: eye.y - 300)).dy < 0)
    let diagonal = offset(eye, CGPoint(x: eye.x - 300, y: eye.y - 300))
    #expect(diagonal.dx < 0 && diagonal.dy < 0)
}

@Test func pupilStaysInsideTheOutline() {
    for distance in [1.0, 5, 20, 100, 1_000, 100_000] {
        for angle in stride(from: 0.0, to: 2 * Double.pi, by: 0.3) {
            let pointer = CGPoint(x: eyes.left.x + cos(angle) * distance, y: eyes.left.y + sin(angle) * distance)
            #expect(length(offset(eyes.left, pointer)) <= geometry.travel + 0.0001)
        }
    }
}

@Test func eyesConvergeWhenThePointerIsNear() {
    let pointer = CGPoint(x: (eyes.left.x + eyes.right.x) / 2, y: eyes.left.y - 14)
    #expect(offset(eyes.left, pointer).dx > 0)
    #expect(offset(eyes.right, pointer).dx < 0)
}

@Test func eyesLookAlmostParallelWhenThePointerIsFar() {
    let pointer = CGPoint(x: eyes.left.x - 900, y: eyes.left.y - 1200)
    let difference = abs(degrees(offset(eyes.left, pointer)) - degrees(offset(eyes.right, pointer)))
    #expect(difference < 2)
}

@Test func pupilMovesFartherOutAsThePointerMovesAway() {
    let reaches = [30.0, 120, 400, 1_500].map { length(offset(eyes.left, CGPoint(x: eyes.left.x, y: eyes.left.y - $0))) }
    #expect(reaches == reaches.sorted())
    #expect(Set(reaches).count == reaches.count)
}

@Test func pupilSitsOnThePointerInsideTheEye() {
    #expect(offset(eyes.left, eyes.left) == .zero)
    let inside = offset(eyes.left, CGPoint(x: eyes.left.x + 1, y: eyes.left.y - 1))
    #expect(abs(inside.dx - 1) < 0.0001 && abs(inside.dy + 1) < 0.0001)
}
