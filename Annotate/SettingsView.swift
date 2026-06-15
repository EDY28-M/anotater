import SwiftUI

struct SettingsView: View {
    @State private var selectedTab = 0
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var localization = LocalizationManager.shared

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                CustomTabButton(
                    icon: "gearshape",
                    label: L10n.tabGeneral,
                    isSelected: selectedTab == 0
                ) {
                    selectedTab = 0
                }

                CustomTabButton(
                    icon: "keyboard",
                    label: L10n.tabShortcuts,
                    isSelected: selectedTab == 1
                ) {
                    selectedTab = 1
                }
            }
            .frame(height: 60)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            Group {
                if selectedTab == 0 {
                    GeneralSettingsView()
                } else {
                    ShortcutsSettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            HStack {
                Spacer()
                Button(L10n.done) {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 600, height: 600)
        .id(localization.language)
    }
}

struct CustomTabButton: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(isSelected ? .blue : .secondary)

                Text(label)
                    .font(.system(size: 10))
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(isSelected ? Color.blue.opacity(0.08) : Color.clear)
            .contentShape(SwiftUI.Rectangle())
        }
        .buttonStyle(.plain)
    }
}