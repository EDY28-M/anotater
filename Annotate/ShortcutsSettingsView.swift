import SwiftUI

struct ShortcutsSettingsView: View {
    @State private var shortcuts: [ShortcutKey: String] = ShortcutManager.shared.allShortcuts
    @State private var editingShortcut: ShortcutKey?
    @State private var showResetConfirmation = false
    @ObservedObject private var localization = LocalizationManager.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                SettingsSection(
                    icon: "pencil.tip",
                    title: L10n.sectionDrawingTools,
                    subtitle: L10n.sectionDrawingToolsSubtitle
                ) {
                    ShortcutSettingRow(
                        tool: .pen,
                        label: L10n.shortcutName(.pen),
                        description: L10n.shortcutDescription(.pen),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .arrow,
                        label: L10n.shortcutName(.arrow),
                        description: L10n.shortcutDescription(.arrow),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .line,
                        label: L10n.shortcutName(.line),
                        description: L10n.shortcutDescription(.line),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .highlighter,
                        label: L10n.shortcutName(.highlighter),
                        description: L10n.shortcutDescription(.highlighter),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                }

                Divider()

                SettingsSection(
                    icon: "square.on.circle",
                    title: L10n.sectionShapes,
                    subtitle: L10n.sectionShapesSubtitle
                ) {
                    ShortcutSettingRow(
                        tool: .circle,
                        label: L10n.shortcutName(.circle),
                        description: L10n.shortcutDescription(.circle),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                }

                Divider()

                SettingsSection(
                    icon: "wand.and.stars",
                    title: L10n.sectionAdvancedTools,
                    subtitle: L10n.sectionAdvancedToolsSubtitle
                ) {
                    ShortcutSettingRow(
                        tool: .counter,
                        label: L10n.shortcutName(.counter),
                        description: L10n.shortcutDescription(.counter),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .rectangle,
                        label: L10n.shortcutName(.rectangle),
                        description: L10n.shortcutDescription(.rectangle),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .text,
                        label: L10n.shortcutName(.text),
                        description: L10n.shortcutDescription(.text),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .select,
                        label: L10n.shortcutName(.select),
                        description: L10n.shortcutDescription(.select),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .eraser,
                        label: L10n.shortcutName(.eraser),
                        description: L10n.shortcutDescription(.eraser),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                }

                Divider()

                SettingsSection(
                    icon: "slider.horizontal.3",
                    title: L10n.sectionUtilities,
                    subtitle: L10n.sectionUtilitiesSubtitle
                ) {
                    ShortcutSettingRow(
                        tool: .colorPicker,
                        label: L10n.shortcutName(.colorPicker),
                        description: L10n.shortcutDescription(.colorPicker),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .lineWidthPicker,
                        label: L10n.shortcutName(.lineWidthPicker),
                        description: L10n.shortcutDescription(.lineWidthPicker),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .toggleBoard,
                        label: L10n.shortcutName(.toggleBoard),
                        description: L10n.shortcutDescription(.toggleBoard),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    ShortcutSettingRow(
                        tool: .toggleClickEffects,
                        label: L10n.shortcutName(.toggleClickEffects),
                        description: L10n.shortcutDescription(.toggleClickEffects),
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                }

                Divider()

                HStack {
                    Spacer()
                    Button {
                        showResetConfirmation = true
                    } label: {
                        Label(L10n.resetAllToDefault, systemImage: "arrow.counterclockwise")
                            .font(.system(size: 13, weight: .medium))
                            .padding(.vertical, 4)
                            .padding(.horizontal, 8)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 60)
        }
        .onAppear {
            shortcuts = ShortcutManager.shared.allShortcuts
        }
        .alert(L10n.resetShortcutsTitle, isPresented: $showResetConfirmation) {
            Button(L10n.cancel, role: .cancel) {}
            Button(L10n.reset, role: .destructive) {
                ShortcutManager.shared.resetAllToDefault()
                shortcuts = ShortcutManager.shared.allShortcuts
                editingShortcut = nil
            }
        } message: {
            Text(L10n.resetShortcutsMessage)
        }
    }
}

struct ShortcutSettingRow: View {
    let tool: ShortcutKey
    let label: String
    let description: String
    @Binding var shortcuts: [ShortcutKey: String]
    @Binding var editingShortcut: ShortcutKey?

    @State private var isHoveringKey = false
    @State private var isHoveringReset = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
                Text(description)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 8) {
                if editingShortcut == tool {
                    ShortcutField(
                        tool: tool,
                        shortcuts: $shortcuts,
                        editingShortcut: $editingShortcut
                    )
                    .frame(minWidth: 60)
                } else {
                    Button(action: { editingShortcut = tool }) {
                        Text(ShortcutManager.shared.displayShortcut(for: tool))
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(.primary)
                            .frame(minWidth: 32)
                            .padding(.vertical, 4)
                            .padding(.horizontal, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(colorScheme == .dark ? Color(white: 0.35) : Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(
                                                colorScheme == .dark
                                                    ? Color(white: 0.45) : Color(white: 0.8),
                                                lineWidth: 1.0)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .opacity(isHoveringKey ? 0.8 : 1.0)
                    .onHover { isHoveringKey = $0 }

                    Button {
                        ShortcutManager.shared.resetToDefault(tool: tool)
                        shortcuts = ShortcutManager.shared.allShortcuts
                        editingShortcut = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(isHoveringReset ? .secondary : .tertiary)
                    }
                    .buttonStyle(.plain)
                    .help(L10n.resetToDefaultHelp)
                    .onHover { isHoveringReset = $0 }
                }
            }
        }
    }
}