import Combine
import Foundation
import SwiftUI

extension Notification.Name {
    static let languageDidChange = Notification.Name("languageDidChange")
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case spanish = "es"
    case english = "en"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .spanish: return "Español"
        case .english: return "English"
        }
    }
}

@MainActor
final class LocalizationManager: ObservableObject {
    static var shared = LocalizationManager()
    nonisolated(unsafe) static var currentLanguage: AppLanguage = .spanish

    @Published private(set) var language: AppLanguage

    private let defaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.defaults = userDefaults
        let stored = userDefaults.string(forKey: UserDefaults.appLanguageKey)
        let resolved = AppLanguage(rawValue: stored ?? "") ?? .spanish
        self.language = resolved
        Self.currentLanguage = resolved
    }

    func setLanguage(_ language: AppLanguage) {
        guard self.language != language else { return }
        self.language = language
        Self.currentLanguage = language
        defaults.set(language.rawValue, forKey: UserDefaults.appLanguageKey)
        NotificationCenter.default.post(name: .languageDidChange, object: nil)
    }
}

enum L10n {
    private static var isSpanish: Bool { LocalizationManager.currentLanguage == .spanish }

    private static func s(english: String, spanish: String) -> String {
        isSpanish ? spanish : english
    }

    // MARK: - Menu

    static var menuColor: String { s(english: "Color", spanish: "Color") }
    static var menuLineWidth: String { s(english: "Line Width", spanish: "Grosor de línea") }
    static func currentTool(_ tool: ToolType) -> String {
        s(english: "Current Tool: \(tool.displayName)", spanish: "Herramienta actual: \(tool.displayName)")
    }
    static var menuClearAll: String { s(english: "Clear All", spanish: "Borrar todo") }
    static var menuUndo: String { s(english: "Undo", spanish: "Deshacer") }
    static var menuRedo: String { s(english: "Redo", spanish: "Rehacer") }
    static var menuSettings: String { s(english: "Settings...", spanish: "Ajustes...") }
    static var menuCheckForUpdates: String { s(english: "Check for Updates...", spanish: "Buscar actualizaciones...") }
    static var menuClose: String { s(english: "Close", spanish: "Cerrar") }
    static var menuQuit: String { s(english: "Quit", spanish: "Salir") }

    static var menuRegionZoom: String { s(english: "Region Zoom", spanish: "Zoom de región") }
    static var menuCancelRegionZoom: String { s(english: "Cancel Region Zoom", spanish: "Cancelar zoom de región") }
    static var menuCloseRegionZoom: String { s(english: "Close Region Zoom", spanish: "Cerrar zoom de región") }

    static func showBoard(_ boardType: String) -> String {
        s(english: "Show \(boardType)", spanish: "Mostrar \(boardType)")
    }
    static func hideBoard(_ boardType: String) -> String {
        s(english: "Hide \(boardType)", spanish: "Ocultar \(boardType)")
    }
    static var boardWhiteboard: String { s(english: "Whiteboard", spanish: "Pizarra blanca") }
    static var boardBlackboard: String { s(english: "Blackboard", spanish: "Pizarra negra") }

    static var menuEnableCursorHighlight: String {
        s(english: "Enable Cursor Highlight", spanish: "Activar resaltado del cursor")
    }
    static var menuDisableCursorHighlight: String {
        s(english: "Disable Cursor Highlight", spanish: "Desactivar resaltado del cursor")
    }

    static var drawingModeFade: String { s(english: "Drawing Mode: Fade", spanish: "Modo de dibujo: Desvanecer") }
    static var drawingModePersist: String { s(english: "Drawing Mode: Persist", spanish: "Modo de dibujo: Persistir") }
    static var fade: String { s(english: "Fade", spanish: "Desvanecer") }
    static var persist: String { s(english: "Persist", spanish: "Persistir") }

    static var overlayModeAlwaysOn: String {
        s(english: "Overlay Mode: Always-On", spanish: "Modo de superposición: Siempre activo")
    }
    static var overlayModeInteractive: String {
        s(english: "Overlay Mode: Interactive", spanish: "Modo de superposición: Interactivo")
    }
    static var alwaysOnMode: String { s(english: "Always-On Mode", spanish: "Modo siempre activo") }
    static var exitAlwaysOnMode: String { s(english: "Exit Always-On Mode", spanish: "Salir del modo siempre activo") }

    // MARK: - Tools

    static func toolName(_ tool: ToolType) -> String {
        switch tool {
        case .pen: return s(english: "Pen", spanish: "Lápiz")
        case .arrow: return s(english: "Arrow", spanish: "Flecha")
        case .line: return s(english: "Line", spanish: "Línea")
        case .highlighter: return s(english: "Highlighter", spanish: "Resaltador")
        case .rectangle: return s(english: "Rectangle", spanish: "Rectángulo")
        case .circle: return s(english: "Circle", spanish: "Círculo")
        case .text: return s(english: "Text", spanish: "Texto")
        case .counter: return s(english: "Counter", spanish: "Contador")
        case .eraser: return s(english: "Eraser", spanish: "Borrador")
        case .select: return s(english: "Select", spanish: "Seleccionar")
        }
    }

    static func shortcutName(_ key: ShortcutKey) -> String {
        switch key {
        case .pen: return toolName(.pen)
        case .arrow: return toolName(.arrow)
        case .line: return toolName(.line)
        case .highlighter: return toolName(.highlighter)
        case .rectangle: return toolName(.rectangle)
        case .circle: return toolName(.circle)
        case .counter: return toolName(.counter)
        case .text: return toolName(.text)
        case .select: return toolName(.select)
        case .eraser: return toolName(.eraser)
        case .colorPicker: return s(english: "Color Picker", spanish: "Selector de color")
        case .lineWidthPicker: return s(english: "Line Width", spanish: "Grosor de línea")
        case .toggleBoard: return s(english: "Toggle Board", spanish: "Alternar pizarra")
        case .toggleClickEffects: return s(english: "Toggle Cursor Highlight", spanish: "Alternar resaltado del cursor")
        }
    }

    static func shortcutDescription(_ key: ShortcutKey) -> String {
        switch key {
        case .pen: return s(english: "Draw freeform pen strokes", spanish: "Dibujar trazos libres con lápiz")
        case .arrow: return s(english: "Draw directional arrows", spanish: "Dibujar flechas direccionales")
        case .line: return s(english: "Draw straight lines", spanish: "Dibujar líneas rectas")
        case .highlighter: return s(english: "Highlight with transparency", spanish: "Resaltar con transparencia")
        case .rectangle: return s(english: "Draw rectangular shapes", spanish: "Dibujar formas rectangulares")
        case .circle: return s(english: "Draw circular shapes", spanish: "Dibujar formas circulares")
        case .counter: return s(english: "Add numbered counters", spanish: "Añadir contadores numerados")
        case .text: return s(english: "Add text annotations", spanish: "Añadir anotaciones de texto")
        case .select: return s(english: "Select and edit annotations", spanish: "Seleccionar y editar anotaciones")
        case .eraser: return s(english: "Remove annotations by dragging", spanish: "Eliminar anotaciones arrastrando")
        case .colorPicker: return s(english: "Choose annotation color", spanish: "Elegir color de anotación")
        case .lineWidthPicker: return s(english: "Adjust stroke width", spanish: "Ajustar grosor del trazo")
        case .toggleBoard: return s(english: "Show or hide board background", spanish: "Mostrar u ocultar fondo de pizarra")
        case .toggleClickEffects: return s(english: "Enable or disable cursor visual feedback", spanish: "Activar o desactivar efectos visuales del cursor")
        }
    }

    static func cursorStyleName(_ style: ActiveCursorStyle) -> String {
        switch style {
        case .none: return s(english: "Default", spanish: "Predeterminado")
        case .outline: return s(english: "Outline", spanish: "Contorno")
        case .circle: return s(english: "Circle", spanish: "Círculo")
        case .crosshair: return s(english: "Crosshair", spanish: "Punto de mira")
        }
    }

    // MARK: - Feedback

    static var counterReset: String { s(english: "Counter Reset", spanish: "Contador reiniciado") }
    static func lineWidthFeedback(_ width: CGFloat) -> String {
        String(format: s(english: "Line Width: %.2f px", spanish: "Grosor: %.2f px"), width)
    }
    static func fontSizeFeedback(_ size: CGFloat) -> String {
        String(format: s(english: "Font Size: %.0f pt", spanish: "Tamaño de fuente: %.0f pt"), size)
    }
    static var cursorHighlightOn: String { s(english: "Cursor Highlight On", spanish: "Resaltado activado") }
    static var cursorHighlightOff: String { s(english: "Cursor Highlight Off", spanish: "Resaltado desactivado") }
    static var persistMode: String { s(english: "Persist Mode", spanish: "Modo persistir") }
    static var fadeMode: String { s(english: "Fade Mode", spanish: "Modo desvanecer") }

    // MARK: - Settings

    static var settingsTitle: String { s(english: "Annotate Settings", spanish: "Ajustes de Annotate") }
    static var aboutTitle: String { s(english: "About Annotate", spanish: "Acerca de Annotate") }
    static var tabGeneral: String { s(english: "General", spanish: "General") }
    static var tabShortcuts: String { s(english: "Shortcuts", spanish: "Atajos") }
    static var done: String { s(english: "Done", spanish: "Listo") }

    static var sectionLanguage: String { s(english: "Language", spanish: "Idioma") }
    static var sectionLanguageSubtitle: String {
        s(english: "Choose the display language for menus and settings", spanish: "Elige el idioma de menús y ajustes")
    }
    static var languageLabel: String { s(english: "Display Language", spanish: "Idioma de la interfaz") }

    static var sectionKeyboardShortcuts: String { s(english: "Keyboard Shortcuts", spanish: "Atajos de teclado") }
    static var sectionKeyboardShortcutsSubtitle: String {
        s(english: "Set keyboard shortcuts to activate Annotate and jump to specific modes",
          spanish: "Configura atajos para activar Annotate y cambiar de modo")
    }
    static var activationShortcut: String { s(english: "Activation Shortcut", spanish: "Atajo de activación") }
    static var activationShortcutDesc: String {
        s(english: "Primary keyboard shortcut to activate Annotate",
          spanish: "Atajo principal para activar Annotate")
    }
    static var requiresModifiers: String {
        s(english: "Requires modifier keys (⌘, ⌥, ⌃, or ⇧)",
          spanish: "Requiere teclas modificadoras (⌘, ⌥, ⌃ o ⇧)")
    }
    static var regionZoomShortcut: String { s(english: "Region Zoom", spanish: "Zoom de región") }
    static var regionZoomShortcutDesc: String {
        s(english: "Select an area and scroll to zoom", spanish: "Selecciona un área y usa la rueda para hacer zoom")
    }
    static var defaultControlZ: String { s(english: "Default: Control + Z", spanish: "Predeterminado: Control + Z") }
    static var alwaysOnShortcut: String { s(english: "Always-On Mode", spanish: "Modo siempre activo") }
    static var alwaysOnShortcutDesc: String {
        s(english: "Keep Annotate active without auto-hide",
          spanish: "Mantener Annotate activo sin ocultarse automáticamente")
    }

    static var sectionRegionZoom: String { s(english: "Region Zoom", spanish: "Zoom de región") }
    static var sectionRegionZoomSubtitle: String {
        s(english: "Minimal area capture and scroll zoom",
          spanish: "Captura de área y zoom con la rueda")
    }
    static var regionZoomDrag: String {
        s(english: "Control + Z — drag to select an area",
          spanish: "Control + Z — arrastra para seleccionar un área")
    }
    static var regionZoomScroll: String {
        s(english: "Scroll up — zoom in, scroll down — zoom out",
          spanish: "Rueda arriba — acercar, rueda abajo — alejar")
    }
    static var regionZoomPan: String {
        s(english: "Click and drag — pan inside the image",
          spanish: "Clic y arrastrar — desplazar dentro de la imagen")
    }
    static var regionZoomClose: String {
        s(english: "Esc or Control + Z — close", spanish: "Esc o Control + Z — cerrar")
    }

    static var sectionApplication: String { s(english: "Application", spanish: "Aplicación") }
    static var sectionApplicationSubtitle: String {
        s(english: "Configure app launch and display options",
          spanish: "Configura el inicio y la visualización de la app")
    }
    static var clearDrawingsOnToggle: String { s(english: "Clear Drawings on Toggle", spanish: "Borrar al desactivar") }
    static var clearDrawingsOnToggleDesc: String {
        s(english: "Clear all drawings when toggling overlay off",
          spanish: "Borrar todos los dibujos al desactivar la superposición")
    }
    static var hideToolFeedback: String { s(english: "Hide Tool Feedback", spanish: "Ocultar avisos de herramienta") }
    static var hideToolFeedbackDesc: String {
        s(english: "Disable visual feedback when switching tools",
          spanish: "Desactivar avisos visuales al cambiar de herramienta")
    }
    static var showInDock: String { s(english: "Show in Dock", spanish: "Mostrar en el Dock") }
    static var showInDockDesc: String {
        s(english: "Display Annotate icon in the Dock", spanish: "Mostrar el icono de Annotate en el Dock")
    }
    static var persistTextMode: String { s(english: "Persist Text Mode", spanish: "Mantener modo texto") }
    static var persistTextModeDesc: String {
        s(english: "Stay in text mode after pressing Enter",
          spanish: "Permanecer en modo texto tras pulsar Enter")
    }

    static var sectionBoard: String { s(english: "Board Settings", spanish: "Ajustes de pizarra") }
    static var sectionBoardSubtitle: String {
        s(english: "Customize board appearance and visibility",
          spanish: "Personaliza la apariencia y visibilidad de la pizarra")
    }
    static var enableBoard: String { s(english: "Enable Board", spanish: "Activar pizarra") }
    static var enableBoardDesc: String {
        s(english: "Show whiteboard or blackboard background",
          spanish: "Mostrar fondo de pizarra blanca o negra")
    }
    static var boardOpacity: String { s(english: "Board Opacity", spanish: "Opacidad de la pizarra") }

    static var sectionTextTool: String { s(english: "Text Tool", spanish: "Herramienta de texto") }
    static var sectionTextToolSubtitle: String {
        s(english: "Adjust the default font size for text annotations",
          spanish: "Ajusta el tamaño de fuente predeterminado para anotaciones de texto")
    }
    static var defaultTextSize: String { s(english: "Default Text Size", spanish: "Tamaño de texto predeterminado") }

    static var sectionActiveCursor: String { s(english: "Active Cursor", spanish: "Cursor activo") }
    static var sectionActiveCursorSubtitle: String {
        s(english: "Cursor appearance when overlay is active",
          spanish: "Apariencia del cursor cuando la superposición está activa")
    }
    static var cursorStyle: String { s(english: "Cursor Style", spanish: "Estilo del cursor") }
    static var cursorStyleDesc: String {
        s(english: "Choose how the cursor appears while annotating",
          spanish: "Elige cómo se muestra el cursor al anotar")
    }
    static var cursorSize: String { s(english: "Cursor Size", spanish: "Tamaño del cursor") }

    static var sectionCursorHighlight: String { s(english: "Cursor Highlight", spanish: "Resaltado del cursor") }
    static var sectionCursorHighlightSubtitle: String {
        s(english: "Spotlight and click effects for presentations",
          spanish: "Foco y efectos de clic para presentaciones")
    }
    static var enableCursorSpotlight: String { s(english: "Enable Cursor Spotlight", spanish: "Activar foco del cursor") }
    static var enableCursorSpotlightDesc: String {
        s(english: "Show spotlight following cursor", spanish: "Mostrar foco que sigue al cursor")
    }
    static var spotlightSize: String { s(english: "Spotlight Size", spanish: "Tamaño del foco") }
    static var enableClickEffect: String { s(english: "Enable Click Effect", spanish: "Activar efecto de clic") }
    static var enableClickEffectDesc: String {
        s(english: "Ripple on click + highlight while holding",
          spanish: "Onda al hacer clic + resaltado al mantener pulsado")
    }
    static var clickEffectSize: String { s(english: "Click Effect Size", spanish: "Tamaño del efecto de clic") }
    static var effectColor: String { s(english: "Effect Color", spanish: "Color del efecto") }

    static var sectionDrawingTools: String { s(english: "Drawing Tools", spanish: "Herramientas de dibujo") }
    static var sectionDrawingToolsSubtitle: String {
        s(english: "Numbers ⌃1–⌃6 for tools; letters ⌃Q rectangle, ⌃T text…",
          spanish: "Números ⌃1–⌃6 para herramientas; letras ⌃Q rectángulo, ⌃T texto…")
    }
    static var sectionShapes: String { s(english: "Shapes", spanish: "Formas") }
    static var sectionShapesSubtitle: String {
        s(english: "Geometric shape shortcuts", spanish: "Atajos de formas geométricas")
    }
    static var sectionAdvancedTools: String { s(english: "Advanced Tools", spanish: "Herramientas avanzadas") }
    static var sectionAdvancedToolsSubtitle: String {
        s(english: "Additional annotation features", spanish: "Funciones adicionales de anotación")
    }
    static var sectionUtilities: String { s(english: "Utilities", spanish: "Utilidades") }
    static var sectionUtilitiesSubtitle: String {
        s(english: "Color, width, and board controls", spanish: "Controles de color, grosor y pizarra")
    }
    static var resetAllToDefault: String { s(english: "Reset All to Default", spanish: "Restablecer todo") }
    static var resetShortcutsTitle: String { s(english: "Reset All Shortcuts?", spanish: "¿Restablecer todos los atajos?") }
    static var cancel: String { s(english: "Cancel", spanish: "Cancelar") }
    static var reset: String { s(english: "Reset", spanish: "Restablecer") }
    static var resetShortcutsMessage: String {
        s(english: "This will reset all keyboard shortcuts to their default values. This action cannot be undone.",
          spanish: "Se restablecerán todos los atajos a sus valores predeterminados. Esta acción no se puede deshacer.")
    }
    static var resetToDefaultHelp: String { s(english: "Reset to default", spanish: "Restablecer predeterminado") }
    static var recordingShortcut: String {
        s(english: "Press ⌃ + key...", spanish: "Pulsa ⌃ + tecla...")
    }

    // MARK: - About

    static func version(_ version: String, build: String) -> String {
        s(english: "Version \(version) (\(build))", spanish: "Versión \(version) (\(build))")
    }
    static var checkForUpdates: String { s(english: "Check for Updates", spanish: "Buscar actualizaciones") }
    static var automaticUpdatesEnabled: String {
        s(english: "Automatic updates are enabled", spanish: "Las actualizaciones automáticas están activadas")
    }
    static var reportIssue: String { s(english: "Report Issue", spanish: "Reportar problema") }
    static func createdBy(_ name: String) -> String {
        s(english: "Created by \(name)", spanish: "Creado por \(name)")
    }
}