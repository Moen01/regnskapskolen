import XCTest
@testable import RegnskapKit

final class WindowPlacementTests: XCTestCase {
    // A laptop with two monitors above it, in AppKit's global coordinates (y grows upwards).
    private let laptop = WindowPlacement.Screen(frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
                                                visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 949))
    private let left = WindowPlacement.Screen(frame: CGRect(x: -1776, y: 982, width: 2560, height: 1440),
                                              visibleFrame: CGRect(x: -1776, y: 982, width: 2560, height: 1415))
    private let right = WindowPlacement.Screen(frame: CGRect(x: 784, y: 982, width: 2560, height: 1440),
                                               visibleFrame: CGRect(x: 784, y: 982, width: 2560, height: 1415))
    private var screens: [WindowPlacement.Screen] { [laptop, left, right] }
    private let savedOnLaptop = CGRect(x: 136, y: 90, width: 1240, height: 800)

    func testWindowMovesToTheScreenWithThePointer() {
        let frame = WindowPlacement.frame(current: savedOnLaptop, pointer: CGPoint(x: 2000, y: 1700), screens: screens)
        XCTAssertEqual(frame.size, savedOnLaptop.size)
        XCTAssertTrue(right.visibleFrame.contains(frame))
        XCTAssertEqual(frame.midX, right.visibleFrame.midX)
        XCTAssertEqual(frame.midY, right.visibleFrame.midY)
    }

    func testWindowStaysWhereItIsWhenThePointerIsOnItsScreen() {
        let frame = WindowPlacement.frame(current: savedOnLaptop, pointer: CGPoint(x: 534, y: 502), screens: screens)
        XCTAssertEqual(frame, savedOnLaptop)
    }

    func testWindowLargerThanTheTargetScreenIsShrunkToFit() {
        let wide = CGRect(x: 900, y: 1100, width: 2400, height: 1300)
        let frame = WindowPlacement.frame(current: wide, pointer: CGPoint(x: 700, y: 400), screens: screens)
        XCTAssertEqual(frame, laptop.visibleFrame)
    }

    func testPointerOutsideEveryScreenLeavesTheWindowAlone() {
        let frame = WindowPlacement.frame(current: savedOnLaptop, pointer: CGPoint(x: 9000, y: 9000), screens: screens)
        XCTAssertEqual(frame, savedOnLaptop)
    }

    func testPointerOnTheTopEdgeStillCountsAsThatScreen() {
        // NSEvent.mouseLocation reports the top row of pixels as y == maxY.
        let frame = WindowPlacement.frame(current: savedOnLaptop, pointer: CGPoint(x: 2000, y: 2422), screens: screens)
        XCTAssertTrue(right.visibleFrame.contains(frame))
    }
}
