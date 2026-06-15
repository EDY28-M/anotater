import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static func forTool(_ tool: ShortcutKey) -> KeyboardShortcuts.Name {
        KeyboardShortcuts.Name("annotate.tool.\(tool.rawValue)")
    }
}

@MainActor
enum ToolGlobalShortcutRegistry {
    private static var isSetup = false

    static func setup() {
        guard !isSetup else { return }
        isSetup = true

        for tool in ShortcutKey.allCases {
            let name = KeyboardShortcuts.Name.forTool(tool)
            KeyboardShortcuts.onKeyDown(for: name) {
                AppDelegate.shared?.handleGlobalToolShortcut(tool)
            }
        }

        syncFromShortcutManager()
    }

    static func syncFromShortcutManager() {
        for tool in ShortcutKey.allCases {
            let name = KeyboardShortcuts.Name.forTool(tool)
            let keyString = ShortcutManager.shared.getShortcut(for: tool)
            if let shortcut = ToolShortcutRouting.carbonShortcut(for: keyString) {
                KeyboardShortcuts.setShortcut(shortcut, for: name)
            } else {
                KeyboardShortcuts.setShortcut(nil, for: name)
            }
        }
    }
}