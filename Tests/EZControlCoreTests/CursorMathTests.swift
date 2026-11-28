import CoreGraphics
import Testing
@testable import EZControlCore

let mainDisplay = CGRect(x: 0, y: 0, width: 1440, height: 900)
let rightDisplay = CGRect(x: 1440, y: 200, width: 1920, height: 1080)

@Test func clampKeepsInsidePoint() {
    #expect(clampPoint(CGPoint(x: 100, y: 100), to: [mainDisplay]) == CGPoint(x: 100, y: 100))
}

@Test func clampBeyondRightEdge() {
    #expect(clampPoint(CGPoint(x: 5000, y: 100), to: [mainDisplay]) == CGPoint(x: 1439, y: 100))
}

@Test func clampNegative() {
    #expect(clampPoint(CGPoint(x: -50, y: -50), to: [mainDisplay]) == CGPoint(x: 0, y: 0))
}

@Test func clampAllowsSecondDisplay() {
    #expect(clampPoint(CGPoint(x: 2000, y: 1000), to: [mainDisplay, rightDisplay]) == CGPoint(x: 2000, y: 1000))
}

@Test func clampGapSnapsToNearestDisplay() {
    // Below main display, left of the right display's x range: nearest is main's bottom edge.
    #expect(clampPoint(CGPoint(x: 1000, y: 1100), to: [mainDisplay, rightDisplay]) == CGPoint(x: 1000, y: 899))
}

@Test func clampWithNoDisplaysReturnsPoint() {
    #expect(clampPoint(CGPoint(x: 3, y: 4), to: []) == CGPoint(x: 3, y: 4))
}

@Test func accelerateBasics() {
    #expect(accelerate(0, sensitivity: 1) == 0)
    #expect(accelerate(-5, sensitivity: 1) == -accelerate(5, sensitivity: 1))
    #expect(accelerate(10, sensitivity: 1) > accelerate(5, sensitivity: 1) * 2)
    #expect(accelerate(5, sensitivity: 2) == accelerate(5, sensitivity: 1) * 2)
}
