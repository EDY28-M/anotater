import Combine
import KeyboardShortcuts
import SwiftUI

struct GeneralSettingsView: View {
    @AppStorage(UserDefaults.clearDrawingsOnStartKey)
    private var clearDrawingsOnStart = false
    @AppStorage(UserDefaults.hideDockIconKey)
    private var hideDockIcon = false
    @AppStorage(UserDefaults.hideToolFeedbackKey)
    private var hideToolFeedback = false
    @AppStorage(UserDefaults.enableBoardKey)
    private var enableBoard = false
    @AppStorage(UserDefaults.persistTextModeKey)
    private var persistTextMode = false
    @AppStorage(UserDefaults.defaultTextFontSizeKey)
    private var defaultTextSize: Double = Double(defaultTextAnnotationFontSize)
    @ObservedObject private var localization = LocalizationManager.shared
    @State private var boardOpacity: Double = BoardManager.shared.opacity
    @State private var clickEffectsEnabled: Bool = CursorHighlightManager.shared.clickEffectsEnabled
    @State private var cursorHighlightEnabled: Bool = CursorHighlightManager.shared.cursorHighlightEnabled
    @State private var effectColor: Color = Color(CursorHighlightManager.shared.effectColor)
    @State private var effectSize: Double = Double(CursorHighlightManager.shared.effectSize)
    @State private var spotlightSize: Double = Double(CursorHighlightManager.shared.spotlightSize)
    @State private var activeCursorStyle: ActiveCursorStyle = CursorHighlightManager.shared.activeCursorStyle
    @State private var activeCursorSize: Double = Double(CursorHighlightManager.shared.activeCursorSize)

    var body: some View {
        let minTextSize = Double(textAnnotationFontSizeRange.lowerBound)
        let maxTextSize = Double(textAnnotationFontSizeRange.upperBound)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                SettingsSection(
                    icon: "globe",
                    title: L10n.sectionLanguage,
                    subtitle: L10n.sectionLanguageSubtitle
                ) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.languageLabel)
                                .font(.system(size: 13, weight: .semibold))
                        }
                        Spacer()
                        Picker("", selection: Binding(
                            get: { localization.language },
                            set: { localization.setLanguage($0) }
                        )) {
                            ForEach(AppLanguage.allCases) { language in
                                Text(language.displayName).tag(language)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(width: 140)
                    }
                }

                Divider()

                SettingsSection(
                    icon: "keyboard",
                    title: L10n.sectionKeyboardShortcuts,
                    subtitle: L10n.sectionKeyboardShortcutsSubtitle
                ) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.activationShortcut)
                                .font(.system(size: 13, weight: .semibold))
                            Text(L10n.activationShortcutDesc)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                            Text(L10n.requiresModifiers)
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                                .padding(.top, 2)
                        }
                        Spacer()
                        KeyboardShortcuts.Recorder("", name: .toggleOverlay)
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.regionZoomShortcut)
                                .font(.system(size: 13, weight: .semibold))
                            Text(L10n.regionZoomShortcutDesc)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                            Text(L10n.defaultControlZ)
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                                .padding(.top, 2)
                        }
                        Spacer()
                        KeyboardShortcuts.Recorder("", name: .toggleZoom)
                    }

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.alwaysOnShortcut)
                                .font(.system(size: 13, weight: .semibold))
                            Text(L10n.alwaysOnShortcutDesc)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                            Text(L10n.requiresModifiers)
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                                .padding(.top, 2)
                        }
                        Spacer()
                        KeyboardShortcuts.Recorder("", name: .toggleAlwaysOnMode)
                    }
                }

                Divider()

                SettingsSection(
                    icon: "magnifyingglass",
                    title: L10n.sectionRegionZoom,
                    subtitle: L10n.sectionRegionZoomSubtitle
                ) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.regionZoomDrag)
                            .font(.system(size: 13, weight: .semibold))
                        Text(L10n.regionZoomScroll)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Text(L10n.regionZoomPan)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Text(L10n.regionZoomClose)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                SettingsSection(
                    icon: "macwindow",
                    title: L10n.sectionApplication,
                    subtitle: L10n.sectionApplicationSubtitle
                ) {
                    SettingsToggleRow(
                        title: L10n.clearDrawingsOnToggle,
                        description: L10n.clearDrawingsOnToggleDesc,
                        isOn: $clearDrawingsOnStart
                    )

                    SettingsToggleRow(
                        title: L10n.hideToolFeedback,
                        description: L10n.hideToolFeedbackDesc,
                        isOn: $hideToolFeedback
                    )

                    SettingsToggleRow(
                        title: L10n.showInDock,
                        description: L10n.showInDockDesc,
                        isOn: Binding(
                            get: { !hideDockIcon },
                            set: { hideDockIcon = !$0 }
                        )
                    ) {
                        AppDelegate.shared?.updateDockIconVisibility()
                    }

                    SettingsToggleRow(
                        title: L10n.persistTextMode,
                        description: L10n.persistTextModeDesc,
                        isOn: $persistTextMode
                    )
                }

                Divider()

                SettingsSection(
                    icon: "rectangle.inset.filled",
                    title: L10n.sectionBoard,
                    subtitle: L10n.sectionBoardSubtitle
                ) {
                    SettingsToggleRow(
                        title: L10n.enableBoard,
                        description: L10n.enableBoardDesc,
                        isOn: $enableBoard
                    ) {
                        BoardManager.shared.isEnabled = enableBoard
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.boardOpacity)
                            .font(.system(size: 13, weight: .semibold))

                        HStack(spacing: 8) {
                            Text("10%")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .frame(width: 30, alignment: .trailing)

                            Slider(value: $boardOpacity, in: 0.1...1.0)
                                .onChange(of: boardOpacity) { _, newValue in
                                    BoardManager.shared.opacity = newValue
                                }

                            Text("100%")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .frame(width: 35, alignment: .leading)
                        }
                    }
                }

                Divider()

                SettingsSection(
                    icon: "textformat.size",
                    title: L10n.sectionTextTool,
                    subtitle: L10n.sectionTextToolSubtitle
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(L10n.defaultTextSize)
                                .font(.system(size: 13, weight: .semibold))
                            Spacer()
                            Text("\(Int(defaultTextSize)) pt")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 8) {
                            Text("\(Int(minTextSize)) pt")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .frame(width: 50, alignment: .trailing)
                            Slider(value: $defaultTextSize, in: minTextSize...maxTextSize, step: 1)
                            Text("\(Int(maxTextSize)) pt")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .frame(width: 50, alignment: .leading)
                        }
                    }
                }

                Divider()

                SettingsSection(
                    icon: "cursorarrow",
                    title: L10n.sectionActiveCursor,
                    subtitle: L10n.sectionActiveCursorSubtitle
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.cursorStyle)
                                    .font(.system(size: 13, weight: .semibold))
                                Text(L10n.cursorStyleDesc)
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            ActiveCursorPreview(
                                style: activeCursorStyle,
                                color: CursorHighlightManager.shared.annotationColor,
                                size: CGFloat(activeCursorSize)
                            )
                        }
                        Picker("", selection: $activeCursorStyle) {
                            ForEach(ActiveCursorStyle.allCases, id: \.self) { style in
                                Text(style.displayName).tag(style)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .onChange(of: activeCursorStyle) { _, newValue in
                            CursorHighlightManager.shared.activeCursorStyle = newValue
                        }
                    }

                    if activeCursorStyle == .circle || activeCursorStyle == .crosshair {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.cursorSize)
                                .font(.system(size: 13, weight: .semibold))
                            HStack(spacing: 8) {
                                Text("8")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20, alignment: .trailing)
                                Slider(value: $activeCursorSize, in: 8...24)
                                    .onChange(of: activeCursorSize) { _, newValue in
                                        Task { @MainActor in
                                            CursorHighlightManager.shared.activeCursorSize = CGFloat(newValue)
                                        }
                                    }
                                Text("24")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20, alignment: .leading)
                            }
                        }
                    }
                }

                Divider()

                SettingsSection(
                    icon: "cursorarrow.motionlines",
                    title: L10n.sectionCursorHighlight,
                    subtitle: L10n.sectionCursorHighlightSubtitle
                ) {
                    SettingsToggleRow(
                        title: L10n.enableCursorSpotlight,
                        description: L10n.enableCursorSpotlightDesc,
                        isOn: $cursorHighlightEnabled
                    ) {
                        CursorHighlightManager.shared.cursorHighlightEnabled = cursorHighlightEnabled
                    }

                    if cursorHighlightEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.spotlightSize)
                                .font(.system(size: 13, weight: .semibold))
                            HStack(spacing: 8) {
                                Text("30")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 24, alignment: .trailing)
                                Slider(value: $spotlightSize, in: 30...100)
                                    .onChange(of: spotlightSize) { _, newValue in
                                        Task { @MainActor in
                                            CursorHighlightManager.shared.spotlightSize = CGFloat(newValue)
                                        }
                                    }
                                Text("100")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 28, alignment: .leading)
                            }
                        }
                    }

                    SettingsToggleRow(
                        title: L10n.enableClickEffect,
                        description: L10n.enableClickEffectDesc,
                        isOn: $clickEffectsEnabled
                    ) {
                        CursorHighlightManager.shared.clickEffectsEnabled = clickEffectsEnabled
                    }

                    if clickEffectsEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.clickEffectSize)
                                .font(.system(size: 13, weight: .semibold))
                            HStack(spacing: 8) {
                                Text("30")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 24, alignment: .trailing)
                                Slider(value: $effectSize, in: 30...100)
                                    .onChange(of: effectSize) { _, newValue in
                                        Task { @MainActor in
                                            CursorHighlightManager.shared.effectSize = CGFloat(newValue)
                                        }
                                    }
                                Text("100")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 28, alignment: .leading)
                            }
                        }
                    }

                    if clickEffectsEnabled || cursorHighlightEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.effectColor)
                                .font(.system(size: 13, weight: .semibold))
                            HStack(spacing: 6) {
                                ForEach(Array(colorPalette.enumerated()), id: \.offset) { _, color in
                                    PresetColorButton(
                                        color: color,
                                        isSelected: NSColor(effectColor).isClose(to: color)
                                    ) {
                                        effectColor = Color(color)
                                        CursorHighlightManager.shared.effectColor = color
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 60)
        }
        .onAppear {
            syncState()
        }
        .onReceive(NotificationCenter.default.publisher(for: .cursorHighlightStateChanged)) { _ in
            syncState()
        }
    }

    private func syncState() {
        enableBoard = BoardManager.shared.isEnabled
        boardOpacity = BoardManager.shared.opacity
        clickEffectsEnabled = CursorHighlightManager.shared.clickEffectsEnabled
        cursorHighlightEnabled = CursorHighlightManager.shared.cursorHighlightEnabled
        effectColor = Color(CursorHighlightManager.shared.effectColor)
        effectSize = Double(CursorHighlightManager.shared.effectSize)
        spotlightSize = Double(CursorHighlightManager.shared.spotlightSize)
        activeCursorStyle = CursorHighlightManager.shared.activeCursorStyle
        activeCursorSize = Double(CursorHighlightManager.shared.activeCursorSize)
    }
}

private struct PresetColorButton: View {
    let color: NSColor
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SwiftUI.Circle()
                .fill(Color(color))
                .frame(width: 24, height: 24)
                .overlay(
                    SwiftUI.Circle()
                        .strokeBorder(Color.primary.opacity(0.2), lineWidth: 1)
                )
                .overlay(
                    SwiftUI.Circle()
                        .strokeBorder(isSelected ? Color.primary : Color.clear, lineWidth: 2)
                        .padding(-2)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct ActiveCursorPreview: View {
    let style: ActiveCursorStyle
    let color: NSColor
    let size: CGFloat

    var body: some View {
        Canvas { context, canvasSize in
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)

            switch style {
            case .none:
                drawPointerCursor(context: context, center: center, outerColor: .white)

            case .outline:
                drawPointerCursor(context: context, center: center, outerColor: Color(color))

            case .circle:
                let innerSize = size * 0.4
                let strokeWidth = max(2.0, size / 10)
                let outerRect = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
                let innerRect = CGRect(x: center.x - innerSize / 2, y: center.y - innerSize / 2, width: innerSize, height: innerSize)

                context.stroke(Path(ellipseIn: outerRect), with: .color(Color(color)), lineWidth: strokeWidth)
                context.fill(Path(ellipseIn: innerRect), with: .color(Color(color)))

            case .crosshair:
                var path = Path()
                path.move(to: CGPoint(x: center.x - size / 2, y: center.y))
                path.addLine(to: CGPoint(x: center.x + size / 2, y: center.y))
                path.move(to: CGPoint(x: center.x, y: center.y - size / 2))
                path.addLine(to: CGPoint(x: center.x, y: center.y + size / 2))

                context.stroke(path, with: .color(Color(color)), lineWidth: max(2.5, size / 5))
            }
        }
        .frame(width: 40, height: 40)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(6)
    }

    private func drawPointerCursor(context: GraphicsContext, center: CGPoint, outerColor: Color) {
        let offsetX = center.x - 5.7
        let offsetY = center.y - 9.25

        var outerPath = Path()
        outerPath.move(to: CGPoint(x: offsetX, y: offsetY))
        outerPath.addLine(to: CGPoint(x: offsetX, y: offsetY + 16))
        outerPath.addLine(to: CGPoint(x: offsetX + 3.3, y: offsetY + 13.2))
        outerPath.addLine(to: CGPoint(x: offsetX + 6.1, y: offsetY + 18.5))
        outerPath.addLine(to: CGPoint(x: offsetX + 8, y: offsetY + 17.5))
        outerPath.addLine(to: CGPoint(x: offsetX + 9.6, y: offsetY + 16.6))
        outerPath.addLine(to: CGPoint(x: offsetX + 7, y: offsetY + 11.8))
        outerPath.addLine(to: CGPoint(x: offsetX + 11.4, y: offsetY + 11.8))
        outerPath.closeSubpath()

        var innerPath = Path()
        innerPath.move(to: CGPoint(x: offsetX + 1, y: offsetY + 2.8))
        innerPath.addLine(to: CGPoint(x: offsetX + 1, y: offsetY + 14))
        innerPath.addLine(to: CGPoint(x: offsetX + 3.5, y: offsetY + 11.6))
        innerPath.addLine(to: CGPoint(x: offsetX + 6.3, y: offsetY + 16.8))
        innerPath.addLine(to: CGPoint(x: offsetX + 8.2, y: offsetY + 15.9))
        innerPath.addLine(to: CGPoint(x: offsetX + 5.4, y: offsetY + 10.7))
        innerPath.addLine(to: CGPoint(x: offsetX + 9, y: offsetY + 10.7))
        innerPath.closeSubpath()

        context.fill(outerPath, with: .color(outerColor))
        context.fill(innerPath, with: .color(.black))
    }
}