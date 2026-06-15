import XCTest

@testable import Annotate

@MainActor
final class ToolShortcutRoutingTests: XCTestCase {
    func testMatchedToolFindsHighlighter() {
        let event = TestEvents.createKeyEvent(
            type: .keyDown,
            keyCode: 21,
            modifierFlags: .control,
            characters: "4"
        )
        XCTAssertNotNil(event)

        let shortcuts: [ShortcutKey: String] = [.highlighter: "4", .pen: "3"]
        XCTAssertEqual(ToolShortcutRouting.matchedTool(for: event!, shortcuts: shortcuts), .highlighter)
    }

    func testCarbonShortcutMapsPenKey() {
        let shortcut = ToolShortcutRouting.carbonShortcut(for: "3")
        XCTAssertNotNil(shortcut)
        XCTAssertEqual(shortcut?.key, .three)
        XCTAssertEqual(shortcut?.modifiers, ShortcutManager.toolShortcutModifiers)
    }

    func testMatchedToolIgnoresNonControlModifiers() {
        let event = TestEvents.createKeyEvent(
            type: .keyDown,
            keyCode: 4,
            modifierFlags: .command,
            characters: "h"
        )
        XCTAssertNotNil(event)

        let shortcuts: [ShortcutKey: String] = [.highlighter: "h"]
        XCTAssertNil(ToolShortcutRouting.matchedTool(for: event!, shortcuts: shortcuts))
    }

    func testMatchedToolIgnoresBareLetter() {
        let event = TestEvents.createKeyEvent(type: .keyDown, keyCode: 4, characters: "h")
        XCTAssertNotNil(event)

        let shortcuts: [ShortcutKey: String] = [.highlighter: "h"]
        XCTAssertNil(ToolShortcutRouting.matchedTool(for: event!, shortcuts: shortcuts))
    }

    func testLocalMonitorIgnoresSettingsWindow() {
        let event = TestEvents.createKeyEvent(type: .keyDown, keyCode: 35, characters: "p")!
        let context = ToolShortcutContext(
            isSettingsKey: true,
            isColorPopoverOpen: false,
            isLineWidthPopoverOpen: false,
            isMenuOpen: false,
            isOverlayVisible: true,
            isAlwaysOnMode: false,
            isRegionZoomActive: false
        )

        XCTAssertTrue(ToolShortcutRouting.shouldIgnoreForLocalMonitor(event: event, context: context))
    }

    func testGlobalMonitorRequiresActiveOverlay() {
        let event = TestEvents.createKeyEvent(
            type: .keyDown,
            keyCode: 35,
            modifierFlags: .control,
            characters: "p"
        )!
        let inactiveContext = ToolShortcutContext(
            isSettingsKey: false,
            isColorPopoverOpen: false,
            isLineWidthPopoverOpen: false,
            isMenuOpen: false,
            isOverlayVisible: false,
            isAlwaysOnMode: false,
            isRegionZoomActive: false
        )
        XCTAssertFalse(ToolShortcutRouting.shouldHandleGlobalMonitor(event: event, context: inactiveContext))

        let activeContext = ToolShortcutContext(
            isSettingsKey: false,
            isColorPopoverOpen: false,
            isLineWidthPopoverOpen: false,
            isMenuOpen: false,
            isOverlayVisible: true,
            isAlwaysOnMode: false,
            isRegionZoomActive: false
        )
        XCTAssertTrue(ToolShortcutRouting.shouldHandleGlobalMonitor(event: event, context: activeContext))
    }
}