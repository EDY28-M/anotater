import AppKit
import Foundation

extension Notification.Name {
    static let shortcutsDidChange = Notification.Name("shortcutsDidChange")
}

enum ShortcutKey: String, CaseIterable {
    case pen = "p"
    case arrow = "a"
    case line = "l"
    case highlighter = "h"
    case rectangle = "r"
    case circle = "o"
    case counter = "n"
    case text = "t"
    case select = "v"
    case eraser = "e"
    case colorPicker = "c"
    case lineWidthPicker = "w"
    case toggleBoard = "b"
    case toggleClickEffects = "k"

    var defaultKey: String {
        switch self {
        case .arrow: "1"
        case .line: "2"
        case .pen: "3"
        case .highlighter: "4"
        case .rectangle: "q"
        case .circle: "5"
        case .counter: "6"
        case .text: "t"
        case .select: "v"
        case .eraser: "e"
        case .colorPicker: "c"
        case .lineWidthPicker: "w"
        case .toggleBoard: "b"
        case .toggleClickEffects: "k"
        }
    }

    var displayName: String {
        L10n.shortcutName(self)
    }
}

@MainActor
class ShortcutManager: @unchecked Sendable {
    static var shared = ShortcutManager()
    static let toolShortcutModifiers: NSEvent.ModifierFlags = .control

    var isRecordingShortcut = false

    private let defaults: UserDefaults
    private let shortcutPrefix = "shortcut."

    init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults
    }

    func getShortcut(for tool: ShortcutKey) -> String {
        defaults.string(forKey: shortcutPrefix + tool.rawValue) ?? tool.defaultKey
    }

    func displayShortcut(for tool: ShortcutKey) -> String {
        let key = getShortcut(for: tool)
        let displayKey = key.rangeOfCharacter(from: .letters) != nil ? key.uppercased() : key
        return "⌃\(displayKey)"
    }

    /// Migrates shortcuts to the current Control + number/letter layout.
    func migrateToNumberShortcutLayoutIfNeeded() {
        let migrationKey = "toolShortcutLayoutVersion"
        let targetVersion = 3
        guard defaults.integer(forKey: migrationKey) < targetVersion else { return }

        let drawingTools: [ShortcutKey] = [
            .arrow, .line, .pen, .highlighter, .rectangle, .circle, .counter,
        ]
        for tool in drawingTools {
            resetToDefault(tool: tool)
        }

        defaults.set(targetVersion, forKey: migrationKey)
        defaults.synchronize()
    }

    func applyToMenuItem(_ item: NSMenuItem, tool: ShortcutKey) {
        item.keyEquivalent = getShortcut(for: tool)
        item.keyEquivalentModifierMask = Self.toolShortcutModifiers
    }

    func setShortcut(_ key: String, for tool: ShortcutKey) {
        if isShortcutTaken(key, excluding: tool) {
            print("Shortcut '\(key)' is already in use.")
            return
        }
        defaults.set(key, forKey: shortcutPrefix + tool.rawValue)
        defaults.synchronize()
        NotificationCenter.default.post(name: .shortcutsDidChange, object: nil)
    }

    func resetToDefault(tool: ShortcutKey) {
        defaults.removeObject(forKey: shortcutPrefix + tool.rawValue)
        defaults.synchronize()
        NotificationCenter.default.post(name: .shortcutsDidChange, object: nil)
    }

    func resetAllToDefault() {
        ShortcutKey.allCases.forEach { tool in
            defaults.removeObject(forKey: shortcutPrefix + tool.rawValue)
        }
        defaults.synchronize()
        NotificationCenter.default.post(name: .shortcutsDidChange, object: nil)
    }

    func isShortcutTaken(_ key: String, excluding tool: ShortcutKey) -> Bool {
        for otherTool in ShortcutKey.allCases where otherTool != tool {
            if getShortcut(for: otherTool) == key {
                return true
            }
        }
        return false
    }
}

extension ShortcutManager {
    var allShortcuts: [ShortcutKey: String] {
        Dictionary(uniqueKeysWithValues: ShortcutKey.allCases.map { ($0, getShortcut(for: $0)) })
    }
}
