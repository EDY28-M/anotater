import Cocoa
import KeyboardShortcuts

struct ToolShortcutContext {
    var isSettingsKey: Bool
    var isColorPopoverOpen: Bool
    var isLineWidthPopoverOpen: Bool
    var isMenuOpen: Bool
    var isOverlayVisible: Bool
    var isAlwaysOnMode: Bool
    var isRegionZoomActive: Bool
}

@MainActor
enum ToolShortcutRouting {
    private static let modifierMask: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    static func carbonShortcut(for keyString: String) -> KeyboardShortcuts.Shortcut? {
        guard let key = keyboardKey(from: keyString) else { return nil }
        return KeyboardShortcuts.Shortcut(key, modifiers: ShortcutManager.toolShortcutModifiers)
    }

    private static func keyboardKey(from keyString: String) -> KeyboardShortcuts.Key? {
        guard keyString.count == 1, let character = keyString.lowercased().first else {
            return nil
        }

        switch character {
        case "0": return .zero
        case "1": return .one
        case "2": return .two
        case "3": return .three
        case "4": return .four
        case "5": return .five
        case "6": return .six
        case "7": return .seven
        case "8": return .eight
        case "9": return .nine
        case "a": return .a
        case "b": return .b
        case "c": return .c
        case "d": return .d
        case "e": return .e
        case "f": return .f
        case "g": return .g
        case "h": return .h
        case "i": return .i
        case "j": return .j
        case "k": return .k
        case "l": return .l
        case "m": return .m
        case "n": return .n
        case "o": return .o
        case "p": return .p
        case "q": return .q
        case "r": return .r
        case "s": return .s
        case "t": return .t
        case "u": return .u
        case "v": return .v
        case "w": return .w
        case "x": return .x
        case "y": return .y
        case "z": return .z
        default: return nil
        }
    }

    static func matchedTool(
        for event: NSEvent,
        shortcuts: [ShortcutKey: String]? = nil
    ) -> ShortcutKey? {
        guard hasToolShortcutModifiers(event) else {
            return nil
        }

        guard let key = event.charactersIgnoringModifiers?.lowercased(), key.count == 1 else {
            return nil
        }

        let resolvedShortcuts = shortcuts ?? ShortcutManager.shared.allShortcuts
        for tool in ShortcutKey.allCases where resolvedShortcuts[tool] == key {
            return tool
        }
        return nil
    }

    static func hasToolShortcutModifiers(_ event: NSEvent) -> Bool {
        event.modifierFlags.intersection(modifierMask) == ShortcutManager.toolShortcutModifiers
    }

    static func shouldIgnoreForLocalMonitor(event: NSEvent, context: ToolShortcutContext) -> Bool {
        if !hasToolShortcutModifiers(event) {
            return true
        }

        if context.isSettingsKey {
            return true
        }

        if context.isColorPopoverOpen || context.isLineWidthPopoverOpen {
            return true
        }

        if isTextInputActive() {
            return true
        }

        return false
    }

    static func shouldHandleGlobalMonitor(event: NSEvent, context: ToolShortcutContext) -> Bool {
        guard hasToolShortcutModifiers(event) else { return false }
        guard context.isOverlayVisible || context.isAlwaysOnMode || context.isRegionZoomActive else {
            return false
        }
        return !isTextInputActive()
    }

    static func isTextInputActive() -> Bool {
        guard NSApplication.shared.isActive else { return false }
        guard let responder = NSApplication.shared.keyWindow?.firstResponder else { return false }
        return responder is NSTextView || responder is NSTextField
    }
}