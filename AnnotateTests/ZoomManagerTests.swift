import XCTest

@testable import Annotate

@MainActor
final class RegionZoomControllerTests: XCTestCase {
    var controller: RegionZoomController!

    override func setUp() {
        super.setUp()
        controller = RegionZoomController.shared
        controller.deactivate()
    }

    override func tearDown() {
        controller.deactivate()
        super.tearDown()
    }

    func testBeginSelection() {
        controller.beginSelection()
        XCTAssertEqual(controller.state, .selecting)
    }

    func testCompleteCaptureEntersPreview() {
        controller.beginSelection()
        controller.beginDrag(at: NSPoint(x: 100, y: 100))
        controller.updateDrag(to: NSPoint(x: 300, y: 300))
        controller.completeCapture(
            image: NSImage(size: NSSize(width: 200, height: 200)),
            region: CGRect(x: 100, y: 100, width: 200, height: 200)
        )

        XCTAssertEqual(controller.state, .previewing)
        XCTAssertNotNil(controller.capturedImage)
    }

    func testIsValidSelectionRequiresMinimumSize() {
        controller.beginSelection()
        controller.beginDrag(at: NSPoint(x: 100, y: 100))
        controller.updateDrag(to: NSPoint(x: 110, y: 110))
        XCTAssertFalse(controller.isValidSelection)
    }

    func testSourceRectUsesDisplayLocalCoordinates() {
        let screen = NSScreen.main!
        let screenFrame = screen.frame
        let globalRect = CGRect(
            x: screenFrame.origin.x + 100,
            y: screenFrame.origin.y + 100,
            width: 200,
            height: 150
        )

        let sourceRect = RegionZoomCapture.sourceRectForDisplay(
            cocoaGlobalRect: globalRect,
            screen: screen
        )

        XCTAssertEqual(sourceRect.origin.x, 100, accuracy: 0.5)
        XCTAssertEqual(sourceRect.width, 200, accuracy: 0.5)
        XCTAssertEqual(sourceRect.height, 150, accuracy: 0.5)
        XCTAssertEqual(sourceRect.origin.y, screenFrame.height - 100 - 150, accuracy: 0.5)
    }

    func testNormalizedRect() {
        let rect = controller.normalizedRect(from: NSPoint(x: 300, y: 400), to: NSPoint(x: 100, y: 200))
        XCTAssertEqual(rect.origin.x, 100)
        XCTAssertEqual(rect.origin.y, 200)
        XCTAssertEqual(rect.size.width, 200)
        XCTAssertEqual(rect.size.height, 200)
    }
}