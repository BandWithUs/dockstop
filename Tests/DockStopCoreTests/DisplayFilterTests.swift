import Foundation
import XCTest
import DockStopCore

final class DisplayFilterTests: XCTestCase {
    private let left = DisplayEdge(id: 1, bounds: CGRect(x: 0, y: 0, width: 200, height: 100))
    private let right = DisplayEdge(id: 2, bounds: CGRect(x: 200, y: 0, width: 200, height: 100))

    func testOnlyNonSelectedDisplayIsBlocked() {
        let displays = [left, right]
        XCTAssertTrue(shouldBlockDockHover(CGPoint(x: 250, y: 99), displays: displays, allowed: 1, temporarilyUnlocked: false))
        XCTAssertFalse(shouldBlockDockHover(CGPoint(x: 250, y: 99), displays: displays, allowed: 2, temporarilyUnlocked: false))
        XCTAssertFalse(shouldBlockDockHover(CGPoint(x: 50, y: 99), displays: displays, allowed: 1, temporarilyUnlocked: false))
    }

    func testBottomThresholdAndDisplayBoundary() {
        let maxY = right.bounds.maxY
        func blocks(_ y: CGFloat) -> Bool {
            shouldBlockDockHover(CGPoint(x: 250, y: y), displays: [left, right], allowed: 1, temporarilyUnlocked: false)
        }
        XCTAssertTrue(blocks(maxY - 3))
        XCTAssertFalse(blocks(maxY - 3 - 0.0001))
        XCTAssertTrue(blocks(maxY - 0.0001))
        XCTAssertFalse(blocks(maxY))
    }

    func testOptionBypass() {
        let point = CGPoint(x: 250, y: 99)
        XCTAssertTrue(shouldBlockDockHover(point, displays: [left, right], allowed: 1, temporarilyUnlocked: false))
        XCTAssertFalse(shouldBlockDockHover(point, displays: [left, right], allowed: 1, temporarilyUnlocked: true))
    }

    func testOffsetDisplayWithNegativeOrigin() {
        let upperLeft = DisplayEdge(id: 3, bounds: CGRect(x: -160, y: -120, width: 100, height: 100))
        XCTAssertTrue(shouldBlockDockHover(CGPoint(x: -90, y: -23), displays: [left, upperLeft], allowed: 1, temporarilyUnlocked: false))
        XCTAssertFalse(shouldBlockDockHover(CGPoint(x: -90, y: -24), displays: [left, upperLeft], allowed: 1, temporarilyUnlocked: false))
    }

    func testVerticallyStackedDisplaysDoNotBlockCrossing() {
        let below = DisplayEdge(id: 3, bounds: CGRect(x: 200, y: 100, width: 200, height: 100))
        XCTAssertFalse(shouldBlockDockHover(CGPoint(x: 250, y: 99), displays: [left, right, below], allowed: 1, temporarilyUnlocked: false))
        XCTAssertTrue(shouldBlockDockHover(CGPoint(x: 250, y: 199), displays: [left, right, below], allowed: 1, temporarilyUnlocked: false))
    }

    func testPartiallyExposedEdgeOnlyBlocksExposedSegment() {
        let below = DisplayEdge(id: 3, bounds: CGRect(x: 300, y: 100, width: 100, height: 100))
        XCTAssertTrue(shouldBlockDockHover(CGPoint(x: 299, y: 99), displays: [left, right, below], allowed: 1, temporarilyUnlocked: false))
        XCTAssertFalse(shouldBlockDockHover(CGPoint(x: 300, y: 99), displays: [left, right, below], allowed: 1, temporarilyUnlocked: false))
    }

    func testPointOutsideAllDisplaysAndNoDisplays() {
        let point = CGPoint(x: 450, y: 99)
        XCTAssertFalse(shouldBlockDockHover(point, displays: [left, right], allowed: 1, temporarilyUnlocked: false))
        XCTAssertFalse(shouldBlockDockHover(point, displays: [], allowed: 1, temporarilyUnlocked: false))
    }

    func testIdenticalBoundsUseFirstContainingDisplay() {
        let mirror = DisplayEdge(id: 3, bounds: right.bounds)
        let point = CGPoint(x: 250, y: 99)
        XCTAssertFalse(shouldBlockDockHover(point, displays: [right, mirror], allowed: 2, temporarilyUnlocked: false))
        XCTAssertTrue(shouldBlockDockHover(point, displays: [mirror, right], allowed: 2, temporarilyUnlocked: false))
    }

    func testMissingSelectionUsesMainWithoutFallback() {
        let resolved = resolveAllowedDisplay(savedUUID: nil, displays: [(1, "main")], mainDisplay: 1)
        XCTAssertEqual(resolved.id, 1)
        XCTAssertNil(resolved.savedUUID)
        XCTAssertFalse(resolved.usesFallback)
    }

    func testSavedSelectionFallsBackAndReturnsAcrossDisplayChanges() {
        let initial = resolveAllowedDisplay(savedUUID: "external", displays: [(1, "main"), (2, "external")], mainDisplay: 1)
        XCTAssertEqual(initial.id, 2)
        XCTAssertFalse(initial.usesFallback)

        let unplugged = resolveAllowedDisplay(savedUUID: initial.savedUUID, displays: [(1, "main")], mainDisplay: 1)
        XCTAssertEqual(unplugged.id, 1)
        XCTAssertEqual(unplugged.savedUUID, "external")
        XCTAssertTrue(unplugged.usesFallback)

        let replugged = resolveAllowedDisplay(savedUUID: unplugged.savedUUID, displays: [(1, "main"), (5, "external")], mainDisplay: 1)
        XCTAssertEqual(replugged.id, 5)
        XCTAssertEqual(replugged.savedUUID, "external")
        XCTAssertFalse(replugged.usesFallback)
    }
}
