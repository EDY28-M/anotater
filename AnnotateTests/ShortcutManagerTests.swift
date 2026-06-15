import XCTest

@testable import Annotate

@MainActor
final class ShortcutManagerTests: XCTestCase, Sendable {
    nonisolated override func setUp() {
        super.setUp()
        MainActor.assumeIsolated {
            ShortcutManager.shared.resetAllToDefault()
        }
    }

    func testDisplayShortcutIncludesControlModifier() {
        XCTAssertEqual(ShortcutManager.shared.displayShortcut(for: .pen), "⌃3")
        XCTAssertEqual(ShortcutManager.shared.displayShortcut(for: .arrow), "⌃1")
    }

    func testDefaultShortcuts() {
        for tool in ShortcutKey.allCases {
            XCTAssertEqual(
                ShortcutManager.shared.getShortcut(for: tool), tool.defaultKey,
                "Default shortcut for \(tool.displayName) should be \(tool.defaultKey)")
        }
    }

    func testSetNewShortcut() {
        // Set a new shortcut for Pen (provided it doesn't conflict).
        ShortcutManager.shared.setShortcut("f", for: .pen)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .pen), "f", "Pen shortcut should update to 'f'")
    }

    func testDuplicateShortcutNotAllowed() {
        ShortcutManager.shared.setShortcut("1", for: .pen)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .pen), ShortcutKey.pen.defaultKey,
            "Pen shortcut should not update to '1' because Arrow already uses it")
    }

    func testResetToDefault() {
        // Change a shortcut and then reset it.
        ShortcutManager.shared.setShortcut("f", for: .pen)
        XCTAssertEqual(ShortcutManager.shared.getShortcut(for: .pen), "f")
        ShortcutManager.shared.resetToDefault(tool: .pen)
        XCTAssertEqual(ShortcutManager.shared.getShortcut(for: .pen), ShortcutKey.pen.defaultKey)
    }

    func testResetAllToDefault() {
        // Change a few shortcuts and then reset all.
        ShortcutManager.shared.setShortcut("f", for: .pen)
        ShortcutManager.shared.setShortcut("y", for: .arrow)
        ShortcutManager.shared.resetAllToDefault()
        for tool in ShortcutKey.allCases {
            XCTAssertEqual(ShortcutManager.shared.getShortcut(for: tool), tool.defaultKey)
        }
    }

    func testIsShortcutTaken() {
        XCTAssertTrue(
            ShortcutManager.shared.isShortcutTaken("1", excluding: .pen),
            "The shortcut '1' is taken by Arrow")
        XCTAssertFalse(
            ShortcutManager.shared.isShortcutTaken("1", excluding: .arrow),
            "Excluding Arrow, '1' should not be taken")
    }

    func testCounterShortcut() {
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .counter),
            ShortcutKey.counter.defaultKey,
            "Default shortcut for Counter should be '6'"
        )

        // Set a custom shortcut
        ShortcutManager.shared.setShortcut("m", for: .counter)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .counter),
            "m",
            "Counter shortcut should be updated to 'm'"
        )

        // Reset to default
        ShortcutManager.shared.resetToDefault(tool: .counter)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .counter),
            ShortcutKey.counter.defaultKey,
            "Counter shortcut should be reset to default"
        )
    }
    
    func testLineShortcut() {
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .line),
            ShortcutKey.line.defaultKey,
            "Default shortcut for Line should be '2'"
        )

        // Set a custom shortcut for line (use a key not taken by toggleClickEffects)
        ShortcutManager.shared.setShortcut("z", for: .line)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .line),
            "z",
            "Line shortcut should be updated to 'z'"
        )

        // Reset to default
        ShortcutManager.shared.resetToDefault(tool: .line)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .line),
            ShortcutKey.line.defaultKey,
            "Line shortcut should be reset to default"
        )
    }

    func testToggleClickEffectsShortcut() {
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .toggleClickEffects),
            ShortcutKey.toggleClickEffects.defaultKey,
            "Default shortcut for Toggle Cursor Highlight should be 'k'"
        )

        // Set a custom shortcut for toggle cursor highlight
        ShortcutManager.shared.setShortcut("z", for: .toggleClickEffects)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .toggleClickEffects),
            "z",
            "Toggle Cursor Highlight shortcut should be updated to 'z'"
        )

        // Reset to default
        ShortcutManager.shared.resetToDefault(tool: .toggleClickEffects)
        XCTAssertEqual(
            ShortcutManager.shared.getShortcut(for: .toggleClickEffects),
            ShortcutKey.toggleClickEffects.defaultKey,
            "Toggle Cursor Highlight shortcut should be reset to default"
        )
    }

    // MARK: - Default Shortcut Tests
    
    func testAllDefaultShortcuts() {
        XCTAssertEqual(ShortcutKey.arrow.defaultKey, "1", "Arrow should be '1'")
        XCTAssertEqual(ShortcutKey.line.defaultKey, "2", "Line should be '2'")
        XCTAssertEqual(ShortcutKey.pen.defaultKey, "3", "Pen should be '3'")
        XCTAssertEqual(ShortcutKey.highlighter.defaultKey, "4", "Highlighter should be '4'")
        XCTAssertEqual(ShortcutKey.rectangle.defaultKey, "q", "Rectangle should be 'q'")
        XCTAssertEqual(ShortcutKey.circle.defaultKey, "5", "Circle should be '5'")
        XCTAssertEqual(ShortcutKey.counter.defaultKey, "6", "Counter should be '6'")
        XCTAssertEqual(ShortcutKey.text.defaultKey, "t", "Text should be 't'")
        XCTAssertEqual(ShortcutKey.select.defaultKey, "v", "Select should be 'v'")
        XCTAssertEqual(ShortcutKey.colorPicker.defaultKey, "c", "Color Picker should be 'c'")
        XCTAssertEqual(ShortcutKey.lineWidthPicker.defaultKey, "w", "Line Width should be 'w'")
        XCTAssertEqual(ShortcutKey.toggleBoard.defaultKey, "b", "Board should be 'b'")
        XCTAssertEqual(ShortcutKey.toggleClickEffects.defaultKey, "k", "Toggle Cursor Highlight should be 'k'")
    }
    
    func testNoShortcutConflicts() {
        // Verify all default shortcuts are unique
        var shortcuts = Set<String>()
        for tool in ShortcutKey.allCases {
            let shortcut = tool.defaultKey
            XCTAssertFalse(
                shortcuts.contains(shortcut),
                "Shortcut '\(shortcut)' is used by multiple tools"
            )
            shortcuts.insert(shortcut)
        }
        
        // Should have 12 unique shortcuts
        XCTAssertEqual(shortcuts.count, ShortcutKey.allCases.count, "All shortcuts should be unique")
    }
    
    func testDrawingToolNumberShortcuts() {
        XCTAssertEqual(ShortcutKey.arrow.defaultKey, "1")
        XCTAssertEqual(ShortcutKey.line.defaultKey, "2")
        XCTAssertEqual(ShortcutKey.pen.defaultKey, "3")
        XCTAssertEqual(ShortcutKey.highlighter.defaultKey, "4")
        XCTAssertEqual(ShortcutKey.rectangle.defaultKey, "q")
        XCTAssertEqual(ShortcutKey.circle.defaultKey, "5")
        XCTAssertEqual(ShortcutKey.counter.defaultKey, "6")
    }
    
    func testShortcutCustomization() {
        // Verify users can still customize shortcuts
        let customShortcuts = [
            (ShortcutKey.pen, "9"),
            (ShortcutKey.line, "8"),
            (ShortcutKey.highlighter, "0")
        ]
        
        for (tool, customKey) in customShortcuts {
            ShortcutManager.shared.setShortcut(customKey, for: tool)
            XCTAssertEqual(
                ShortcutManager.shared.getShortcut(for: tool),
                customKey,
                "\(tool.displayName) should accept custom shortcut '\(customKey)'"
            )
        }
        
        // Reset and verify defaults are restored
        ShortcutManager.shared.resetAllToDefault()
        XCTAssertEqual(ShortcutManager.shared.getShortcut(for: .pen), "3")
        XCTAssertEqual(ShortcutManager.shared.getShortcut(for: .line), "2")
        XCTAssertEqual(ShortcutManager.shared.getShortcut(for: .highlighter), "4")
    }
}
