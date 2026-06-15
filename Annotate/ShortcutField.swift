import AppKit
import SwiftUI

struct ShortcutField: View {
    let tool: ShortcutKey
    @Binding var shortcuts: [ShortcutKey: String]
    @Binding var editingShortcut: ShortcutKey?

    @Environment(\.colorScheme) private var colorScheme
    @State private var eventMonitor: Any?

    var body: some View {
        Text(L10n.recordingShortcut)
            .font(.system(size: 13))
            .foregroundStyle(.primary)
            .frame(minWidth: 100)
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(colorScheme == .dark ? Color(white: 0.35) : Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.accentColor, lineWidth: 2)
                    )
            )
            .onAppear {
                ShortcutManager.shared.isRecordingShortcut = true
                setupEventMonitor()
            }
            .onDisappear {
                ShortcutManager.shared.isRecordingShortcut = false
                removeEventMonitor()
            }
    }

    private func setupEventMonitor() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { event in
            if event.type == .keyDown && event.keyCode == 53 {
                editingShortcut = nil
                return nil
            }

            if event.type == .leftMouseDown || event.type == .rightMouseDown {
                editingShortcut = nil
                return event
            }

            guard
                ToolShortcutRouting.hasToolShortcutModifiers(event),
                let key = event.charactersIgnoringModifiers?.lowercased(),
                key.count == 1
            else {
                return event
            }

            ShortcutManager.shared.setShortcut(key, for: tool)
            shortcuts = ShortcutManager.shared.allShortcuts
            editingShortcut = nil
            return nil
        }
    }

    private func removeEventMonitor() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}