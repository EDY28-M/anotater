import Carbon
import Cocoa
import Sparkle
import SwiftUI

private enum StatusMenuTag: Int {
    case currentTool = 1
    case currentDrawingMode = 2
    case currentOverlayMode = 3
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSPopoverDelegate, NSMenuDelegate {
    static weak var shared: AppDelegate?

    var statusItem: NSStatusItem!
    var statusBarMenu: NSMenu!
    var colorPopover: NSPopover?
    var lineWidthPopover: NSPopover?
    var currentColor: NSColor = .systemRed
    var hotkeyMonitor: Any?
    var overlayWindows: [NSScreen: OverlayWindow] = [:]
    var settingsWindow: NSWindow?
    var alwaysOnMode: Bool = false
    var aboutWindow: NSWindow?
    var updaterController: SPUStandardUpdaterController!
    let userDefaults: UserDefaults

    // Cursor Highlight
    var cursorHighlightWindows: [NSScreen: CursorHighlightWindow] = [:]
    var globalMouseMoveMonitor: Any?
    var globalMouseClickMonitor: Any?
    var globalMouseUpMonitor: Any?
    var localMouseMoveMonitor: Any?
    var localMouseClickMonitor: Any?
    var localMouseUpMonitor: Any?
    var localFlagsChangedMonitor: Any?
    var localToolKeyMonitor: Any?

    var regionZoomPreviewWindow: RegionZoomPreviewWindow?
    var regionZoomSelectionWindows: [NSScreen: RegionZoomSelectionWindow] = [:]
    var currentMenuTool: ToolType = .pen
    private var isStatusMenuOpen = false

    override init() {
        self.userDefaults = .standard
        super.init()
    }

    init(userDefaults: UserDefaults) {
        self.userDefaults = userDefaults
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        updateDockIconVisibility()

        if let colorData = userDefaults.data(forKey: "SelectedColor"),
            let unarchivedColor = try? NSKeyedUnarchiver.unarchivedObject(
                ofClass: NSColor.self, from: colorData)
        {
            currentColor = unarchivedColor
        }

        // Sync annotation color to cursor highlight manager
        CursorHighlightManager.shared.annotationColor = currentColor

        setupStatusBarItem()
        setupOverlayWindows()

        let persistedFadeMode =
            userDefaults.object(forKey: UserDefaults.fadeModeKey) as? Bool ?? true
        overlayWindows.values.forEach { $0.overlayView.fadeMode = persistedFadeMode }

        let shouldStartInAlwaysOnMode = userDefaults.bool(forKey: UserDefaults.alwaysOnModeKey)
        if shouldStartInAlwaysOnMode {
            DispatchQueue.main.async {
                self.toggleAlwaysOnMode()
            }
        }

        let persistedLineWidth = userDefaults.object(forKey: UserDefaults.lineWidthKey) as? Double ?? 3.0
        overlayWindows.values.forEach { $0.overlayView.currentLineWidth = CGFloat(persistedLineWidth) }

        let enableBoard = userDefaults.bool(forKey: UserDefaults.enableBoardKey)
        overlayWindows.values.forEach {
            $0.boardView.isHidden = !enableBoard
            $0.overlayView.updateAdaptColors(boardEnabled: enableBoard)
        }

        setupBoardObservers()

        #if DEBUG
        let startUpdater = false
        #else
        let startUpdater = true
        #endif

        updaterController = SPUStandardUpdaterController(
            startingUpdater: startUpdater,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )

        setupApplicationMenu()

        setupCursorHighlightWindows()
        setupGlobalMouseMonitors()
        setupCursorHighlightObservers()
        setupRegionZoom()
        setupLanguageObserver()
        ShortcutManager.shared.migrateToNumberShortcutLayoutIfNeeded()
        setupToolShortcutMonitors()
        ToolGlobalShortcutRegistry.setup()
    }

    func applicationWillTerminate(_ notification: Notification) {
        let monitors: [Any?] = [
            globalMouseMoveMonitor,
            globalMouseClickMonitor,
            globalMouseUpMonitor,
            localMouseMoveMonitor,
            localMouseClickMonitor,
            localMouseUpMonitor,
            localFlagsChangedMonitor,
            localToolKeyMonitor
        ]
        monitors.compactMap { $0 }.forEach { NSEvent.removeMonitor($0) }

        globalMouseMoveMonitor = nil
        globalMouseClickMonitor = nil
        globalMouseUpMonitor = nil
        localMouseMoveMonitor = nil
        localMouseClickMonitor = nil
        localMouseUpMonitor = nil
        localFlagsChangedMonitor = nil
        localToolKeyMonitor = nil
    }

    @MainActor
    func updateDockIconVisibility() {
        guard NSApplication.shared.delegate != nil else { return }

        if userDefaults.bool(forKey: UserDefaults.hideDockIconKey) {
            NSApplication.shared.setActivationPolicy(.accessory)
        } else {
            NSApplication.shared.setActivationPolicy(.regular)
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func setupStatusBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if statusItem.button != nil {
            updateStatusBarIcon(with: .gray)

            let menu = NSMenu()

            let colorItem = NSMenuItem(
                title: L10n.menuColor,
                action: #selector(showColorPicker(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(colorItem, tool: .colorPicker)
            menu.addItem(colorItem)

            let lineWidthItem = NSMenuItem(
                title: L10n.menuLineWidth,
                action: #selector(showLineWidthPicker(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(lineWidthItem, tool: .lineWidthPicker)
            menu.addItem(lineWidthItem)

            menu.addItem(NSMenuItem.separator())

            let currentToolItem = NSMenuItem(
                title: L10n.currentTool(currentMenuTool),
                action: nil,
                keyEquivalent: ""
            )
            currentToolItem.tag = StatusMenuTag.currentTool.rawValue
            currentToolItem.isEnabled = false
            menu.addItem(currentToolItem)

            let arrowModeItem = NSMenuItem(
                title: L10n.toolName(.arrow),
                action: #selector(enableArrowMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(arrowModeItem, tool: .arrow)
            menu.addItem(arrowModeItem)

            let lineModeItem = NSMenuItem(
                title: L10n.toolName(.line),
                action: #selector(enableLineMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(lineModeItem, tool: .line)
            menu.addItem(lineModeItem)

            let penModeItem = NSMenuItem(
                title: L10n.toolName(.pen),
                action: #selector(enablePenMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(penModeItem, tool: .pen)
            menu.addItem(penModeItem)

            let highlighterModeItem = NSMenuItem(
                title: L10n.toolName(.highlighter),
                action: #selector(enableHighlighterMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(highlighterModeItem, tool: .highlighter)
            menu.addItem(highlighterModeItem)

            let circleModeItem = NSMenuItem(
                title: L10n.toolName(.circle),
                action: #selector(enableCircleMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(circleModeItem, tool: .circle)
            menu.addItem(circleModeItem)

            let counterModeItem = NSMenuItem(
                title: L10n.toolName(.counter),
                action: #selector(enableCounterMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(counterModeItem, tool: .counter)
            menu.addItem(counterModeItem)

            menu.addItem(NSMenuItem.separator())

            let rectangleModeItem = NSMenuItem(
                title: L10n.toolName(.rectangle),
                action: #selector(enableRectangleMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(rectangleModeItem, tool: .rectangle)
            menu.addItem(rectangleModeItem)

            let textModeItem = NSMenuItem(
                title: L10n.toolName(.text),
                action: #selector(enableTextMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(textModeItem, tool: .text)
            menu.addItem(textModeItem)
            
            let selectModeItem = NSMenuItem(
                title: L10n.toolName(.select),
                action: #selector(enableSelectMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(selectModeItem, tool: .select)
            menu.addItem(selectModeItem)

            let eraserModeItem = NSMenuItem(
                title: L10n.toolName(.eraser),
                action: #selector(enableEraserMode(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(eraserModeItem, tool: .eraser)
            menu.addItem(eraserModeItem)

            menu.addItem(NSMenuItem.separator())

            let boardEnabled = userDefaults.bool(forKey: UserDefaults.enableBoardKey)
            let toggleBoardItem = NSMenuItem(
                title: boardEnabled
                    ? L10n.hideBoard(BoardManager.shared.displayName)
                    : L10n.showBoard(BoardManager.shared.displayName),
                action: #selector(toggleBoardVisibility(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(toggleBoardItem, tool: .toggleBoard)
            menu.addItem(toggleBoardItem)

            let clickEffectsEnabled = CursorHighlightManager.shared.clickEffectsEnabled
            let toggleClickEffectsItem = NSMenuItem(
                title: clickEffectsEnabled ? L10n.menuDisableCursorHighlight : L10n.menuEnableCursorHighlight,
                action: #selector(toggleClickEffects(_:)),
                keyEquivalent: "")
            ShortcutManager.shared.applyToMenuItem(toggleClickEffectsItem, tool: .toggleClickEffects)
            menu.addItem(toggleClickEffectsItem)

            let regionZoomItem = NSMenuItem(
                title: L10n.menuRegionZoom,
                action: #selector(toggleRegionZoom),
                keyEquivalent: "z"
            )
            regionZoomItem.keyEquivalentModifierMask = [.control]
            menu.addItem(regionZoomItem)

            menu.addItem(NSMenuItem.separator())

            let persistedFadeMode =
                userDefaults.object(forKey: UserDefaults.fadeModeKey) as? Bool ?? true
            let currentDrawingModeItem = NSMenuItem(
                title: persistedFadeMode ? L10n.drawingModeFade : L10n.drawingModePersist,
                action: nil,
                keyEquivalent: ""
            )
            currentDrawingModeItem.tag = StatusMenuTag.currentDrawingMode.rawValue
            currentDrawingModeItem.isEnabled = false
            menu.addItem(currentDrawingModeItem)

            let toggleDrawingModeItem = NSMenuItem(
                title: persistedFadeMode ? L10n.persist : L10n.fade,
                action: #selector(toggleFadeMode(_:)),
                keyEquivalent: " "
            )
            toggleDrawingModeItem.keyEquivalentModifierMask = []
            menu.addItem(toggleDrawingModeItem)

            menu.addItem(NSMenuItem.separator())
            
            let currentOverlayModeItem = NSMenuItem(
                title: alwaysOnMode ? L10n.overlayModeAlwaysOn : L10n.overlayModeInteractive,
                action: nil,
                keyEquivalent: ""
            )
            currentOverlayModeItem.tag = StatusMenuTag.currentOverlayMode.rawValue
            currentOverlayModeItem.isEnabled = false
            menu.addItem(currentOverlayModeItem)
            
            let toggleAlwaysOnModeItem = NSMenuItem(
                title: alwaysOnMode ? L10n.exitAlwaysOnMode : L10n.alwaysOnMode,
                action: #selector(toggleAlwaysOnMode),
                keyEquivalent: ""
            )
            menu.addItem(toggleAlwaysOnModeItem)

            menu.addItem(NSMenuItem.separator())

            let clearAllItem = NSMenuItem(
                title: L10n.menuClearAll,
                action: #selector(clearAllAnnotations),
                keyEquivalent: "\u{8}"
            )
            clearAllItem.keyEquivalentModifierMask = [.option]
            menu.addItem(clearAllItem)

            let undoItem = NSMenuItem(
                title: L10n.menuUndo,
                action: #selector(undo),
                keyEquivalent: "z")
            menu.addItem(undoItem)

            let redoItem = NSMenuItem(
                title: L10n.menuRedo,
                action: #selector(redo),
                keyEquivalent: "Z")
            menu.addItem(redoItem)

            menu.addItem(NSMenuItem.separator())

            let settingsItem = NSMenuItem(
                title: L10n.menuSettings,
                action: #selector(showSettings),
                keyEquivalent: ",")
            settingsItem.keyEquivalentModifierMask = [.command]
            menu.addItem(settingsItem)

            let checkForUpdatesItem = NSMenuItem(
                title: L10n.menuCheckForUpdates,
                action: #selector(checkForUpdates),
                keyEquivalent: "")
            menu.addItem(checkForUpdatesItem)

            menu.addItem(NSMenuItem.separator())

            menu.addItem(
                NSMenuItem(
                    title: L10n.menuClose,
                    action: #selector(closeOverlay),
                    keyEquivalent: "w"))

            menu.addItem(
                NSMenuItem(
                    title: L10n.menuQuit, action: #selector(NSApplication.terminate(_:)),
                    keyEquivalent: "q"))

            menu.delegate = self
            assignMenuItemTargets(in: menu)
            statusBarMenu = menu
            statusItem.menu = menu
        }
    }

    private func assignMenuItemTargets(in menu: NSMenu) {
        for item in menu.items where item.action != nil {
            item.target = self
        }
    }

    private func pauseInteractionsForMenu() {
        isStatusMenuOpen = true
        cursorHighlightWindows.values.forEach { window in
            window.stopAnimationLoop()
            window.orderOut(nil)
        }
        CursorHighlightManager.shared.prepareForMenuInteraction()
    }

    private func resumeInteractionsAfterMenu() {
        isStatusMenuOpen = false
        updateAllCursorHighlightWindows()
        CursorHighlightManager.shared.resumeAfterMenuInteraction()
    }

    func menuWillOpen(_ menu: NSMenu) {
        pauseInteractionsForMenu()
    }

    func menuDidClose(_ menu: NSMenu) {
        resumeInteractionsAfterMenu()
    }

    @objc func screenParametersChanged() {
        // Remove windows for screens that no longer exist
        overlayWindows = overlayWindows.filter { screen, _ in
            NSScreen.screens.contains(screen)
        }

        // Add new overlays for newly added screens
        for screen in NSScreen.screens {
            if overlayWindows[screen] == nil {
                let overlayWindow = OverlayWindow(
                    contentRect: screen.frame,
                    styleMask: .borderless,
                    backing: .buffered,
                    defer: false
                )
                overlayWindow.currentColor = currentColor

                let savedLineWidth = userDefaults.object(forKey: UserDefaults.lineWidthKey) as? Double ?? 3.0
                overlayWindow.overlayView.currentLineWidth = CGFloat(savedLineWidth)

                overlayWindows[screen] = overlayWindow
            }
        }

        updateCursorHighlightWindowsForScreenChange()
    }

    func getCurrentScreen() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(mouseLocation) }
    }

    func setupOverlayWindows() {
        for screen in NSScreen.screens {
            // Convert screen coordinates to global coordinates
            let globalFrame = screen.frame

            let overlayWindow = OverlayWindow(
                contentRect: globalFrame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false
            )

            overlayWindow.setFrameOrigin(globalFrame.origin)
            overlayWindow.currentColor = currentColor
            overlayWindows[screen] = overlayWindow
        }
    }

    @objc func showColorPicker(_ sender: Any?) {
        if colorPopover == nil {
            colorPopover = NSPopover()
            colorPopover?.contentViewController = ColorPickerViewController(userDefaults: userDefaults)
            colorPopover?.behavior = .transient
            colorPopover?.delegate = self
        }

        if let button = statusItem.button {
            colorPopover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)

            if let popoverWindow = colorPopover?.contentViewController?.view.window {
                popoverWindow.level = .popUpMenu
            }
        }
    }

    @objc func showLineWidthPicker(_ sender: Any?) {
        if lineWidthPopover == nil {
            lineWidthPopover = NSPopover()
            lineWidthPopover?.contentViewController = LineWidthPickerViewController(userDefaults: userDefaults)
            lineWidthPopover?.behavior = .transient
            lineWidthPopover?.delegate = self
        }

        if let button = statusItem.button {
            lineWidthPopover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)

            if let popoverWindow = lineWidthPopover?.contentViewController?.view.window {
                popoverWindow.level = .popUpMenu
            }
        }
    }

    func popoverWillClose(_ notification: Notification) {
        if let popover = notification.object as? NSPopover {
            if popover == colorPopover {
                colorPopover = nil
            } else if popover == lineWidthPopover {
                lineWidthPopover = nil
            }
        }
    }

    @objc func toggleOverlay() {
        // Always-on mode is incompatible with interactive overlay
        if alwaysOnMode {
            toggleAlwaysOnMode()
        }

        guard let currentScreen = getCurrentScreen(),
            let overlayWindow = overlayWindows[currentScreen]
        else {
            return
        }

        if overlayWindow.isVisible {
            if let activeField = overlayWindow.overlayView.activeTextField {
                overlayWindow.overlayView.finalizeTextAnnotation(activeField)
            }
            updateStatusBarIcon(with: .gray)
            overlayWindow.orderOut(nil)
            CursorHighlightManager.shared.overlayVisibilityChanged()
        } else {
            configureWindowForNormalMode(overlayWindow)

            if userDefaults.bool(forKey: UserDefaults.clearDrawingsOnStartKey) {
                overlayWindow.overlayView.clearAll()
            }

            updateStatusBarIcon(with: currentColor)
            let screenFrame = currentScreen.frame
            overlayWindow.setFrame(screenFrame, display: true)
            overlayWindow.makeKeyAndOrderFront(nil)
            CursorHighlightManager.shared.annotationColor = currentColor
            CursorHighlightManager.shared.overlayVisibilityChanged()
        }
    }

    @objc func toggleAlwaysOnMode() {
        alwaysOnMode.toggle()

        overlayWindows.values.forEach { overlayWindow in
            if let activeField = overlayWindow.overlayView.activeTextField {
                overlayWindow.overlayView.finalizeTextAnnotation(activeField)
            }
            if alwaysOnMode {
                configureWindowForAlwaysOnMode(overlayWindow)
            } else {
                configureWindowForNormalMode(overlayWindow)
                overlayWindow.orderOut(nil)
            }
        }

        let iconColor = alwaysOnMode
            ? currentColor.withAlphaComponent(0.7)
            : .gray
        updateStatusBarIcon(with: iconColor)

        userDefaults.set(alwaysOnMode, forKey: UserDefaults.alwaysOnModeKey)
        updateAlwaysOnMenuItems()
    }

    @objc func closeOverlay() {
        if let currentScreen = getCurrentScreen(),
            let overlayWindow = overlayWindows[currentScreen],
            overlayWindow.isVisible
        {
            if let activeField = overlayWindow.overlayView.activeTextField {
                overlayWindow.overlayView.finalizeTextAnnotation(activeField)
            }
            updateStatusBarIcon(with: .gray)
            overlayWindow.orderOut(nil)
            CursorHighlightManager.shared.overlayVisibilityChanged()
        }
    }

    @objc func closeOverlayAndEnableAlwaysOn() {
        if !alwaysOnMode {
            toggleAlwaysOnMode()
        }
    }

    @objc func showOverlay() {
        if let currentScreen = getCurrentScreen(),
            let overlayWindow = overlayWindows[currentScreen],
            !overlayWindow.isVisible
        {
            configureWindowForNormalMode(overlayWindow)
            updateStatusBarIcon(with: currentColor)
            let screenFrame = currentScreen.frame
            overlayWindow.setFrame(screenFrame, display: true)
            overlayWindow.makeKeyAndOrderFront(nil)
            CursorHighlightManager.shared.annotationColor = currentColor
            CursorHighlightManager.shared.overlayVisibilityChanged()
        }
    }

    func switchTool(to tool: ToolType) {
        if alwaysOnMode {
            toggleAlwaysOnMode()
        }

        overlayWindows.values.forEach { window in
            if window.overlayView.currentTool == .select && tool != .select {
                window.overlayView.selectedObjects.removeAll()
                window.overlayView.needsDisplay = true
            }
            if tool == .text && window.overlayView.currentTool != .text {
                window.overlayView.previousTool = window.overlayView.currentTool
            }
            window.overlayView.currentTool = tool

            guard window.isVisible else { return }

            window.showToolFeedback(tool)
            window.invalidateCursorRects(for: window.overlayView)
            window.overlayView.updateCursor()
        }
        showOverlay()
    }

    @objc func enableArrowMode(_ sender: NSMenuItem) {
        switchTool(to: .arrow)
        updateCurrentToolMenuItem(to: .arrow)
    }

    @objc func enableLineMode(_ sender: NSMenuItem) {
        switchTool(to: .line)
        updateCurrentToolMenuItem(to: .line)
    }

    @objc func enablePenMode(_ sender: NSMenuItem) {
        switchTool(to: .pen)
        updateCurrentToolMenuItem(to: .pen)
    }

    @objc func enableHighlighterMode(_ sender: NSMenuItem) {
        switchTool(to: .highlighter)
        updateCurrentToolMenuItem(to: .highlighter)
    }

    @objc func enableRectangleMode(_ sender: NSMenuItem) {
        switchTool(to: .rectangle)
        updateCurrentToolMenuItem(to: .rectangle)
    }

    @objc func enableCircleMode(_ sender: NSMenuItem) {
        switchTool(to: .circle)
        updateCurrentToolMenuItem(to: .circle)
    }

    @objc func enableCounterMode(_ sender: NSMenuItem) {
        switchTool(to: .counter)
        updateCurrentToolMenuItem(to: .counter)
    }

    @objc func enableTextMode(_ sender: NSMenuItem) {
        switchTool(to: .text)
        updateCurrentToolMenuItem(to: .text)
    }
    
    @objc func enableSelectMode(_ sender: NSMenuItem) {
        switchTool(to: .select)
        updateCurrentToolMenuItem(to: .select)
    }

    @objc func enableEraserMode(_ sender: NSMenuItem) {
        switchTool(to: .eraser)
        updateCurrentToolMenuItem(to: .eraser)
    }

    @objc func toggleBoardVisibility(_ sender: Any?) {
        BoardManager.shared.toggle()
        updateBoardMenuItems()
    }

    func updateBoardMenuItems() {
        guard let menu = statusBarMenu else { return }

        let boardType = BoardManager.shared.displayName
        let boardEnabled = BoardManager.shared.isEnabled

        let toggleBoardItem = menu.items.first { $0.action == #selector(toggleBoardVisibility(_:)) }

        if let item = toggleBoardItem {
            item.title = boardEnabled ? L10n.hideBoard(boardType) : L10n.showBoard(boardType)
        }
    }

    @objc func toggleClickEffects(_ sender: Any?) {
        let newState = !CursorHighlightManager.shared.clickEffectsEnabled
        CursorHighlightManager.shared.clickEffectsEnabled = newState
        CursorHighlightManager.shared.cursorHighlightEnabled = newState
        updateClickEffectsMenuItems()

        let text = newState ? L10n.cursorHighlightOn : L10n.cursorHighlightOff
        let icon = newState ? "👆" : "🚫"
        for (_, window) in overlayWindows where window.isVisible {
            window.showToggleFeedback(text, icon: icon)
        }
    }

    func updateClickEffectsMenuItems() {
        guard let menu = statusBarMenu else { return }
        if let item = menu.items.first(where: { $0.action == #selector(toggleClickEffects(_:)) }) {
            let isEnabled = CursorHighlightManager.shared.clickEffectsEnabled
            item.title = isEnabled ? L10n.menuDisableCursorHighlight : L10n.menuEnableCursorHighlight
        }
    }

    func updateAlwaysOnMenuItems() {
        guard let menu = statusBarMenu else { return }
        
        if let item = menu.items.first(where: { $0.tag == StatusMenuTag.currentOverlayMode.rawValue }) {
            item.title = alwaysOnMode ? L10n.overlayModeAlwaysOn : L10n.overlayModeInteractive
        }
        
        let toggleAlwaysOnModeItem = menu.items.first { $0.action == #selector(toggleAlwaysOnMode) }
        if let item = toggleAlwaysOnModeItem {
            item.title = alwaysOnMode ? L10n.exitAlwaysOnMode : L10n.alwaysOnMode
        }
    }
    
    func updateCurrentToolMenuItem(to tool: ToolType) {
        currentMenuTool = tool
        guard let menu = statusBarMenu else { return }
        
        if let item = menu.items.first(where: { $0.tag == StatusMenuTag.currentTool.rawValue }) {
            item.title = L10n.currentTool(tool)
        }
    }
    
    private func configureWindowForNormalMode(_ overlayWindow: OverlayWindow) {
        overlayWindow.ignoresMouseEvents = false
        overlayWindow.overlayView.isReadOnlyMode = false

        let persistedFadeMode = userDefaults.object(forKey: UserDefaults.fadeModeKey) as? Bool ?? true
        overlayWindow.overlayView.fadeMode = persistedFadeMode
    }

    private func configureWindowForAlwaysOnMode(_ overlayWindow: OverlayWindow) {
        overlayWindow.ignoresMouseEvents = true
        overlayWindow.overlayView.fadeMode = false
        overlayWindow.overlayView.isReadOnlyMode = true

        let screenFrame = overlayWindow.screen?.frame ?? NSScreen.main?.frame ?? .zero
        overlayWindow.setFrame(screenFrame, display: true)
        overlayWindow.orderFront(nil)
        overlayWindow.stopFadeLoop()
    }
    
    private func updateFadeModeMenuItems(isCurrentlyFadeMode: Bool) {
        guard let menu = statusBarMenu else { return }
        
        let currentDrawingModeItem = menu.items.first {
            $0.tag == StatusMenuTag.currentDrawingMode.rawValue
        }
        let toggleDrawingModeItem = menu.items.first {
            $0.action == #selector(toggleFadeMode(_:))
        }

        currentDrawingModeItem?.title = isCurrentlyFadeMode
            ? L10n.drawingModePersist
            : L10n.drawingModeFade

        toggleDrawingModeItem?.title = isCurrentlyFadeMode
            ? L10n.fade
            : L10n.persist
    }

    func setupBoardObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(boardStateChanged),
            name: .boardStateChanged,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(boardAppearanceChanged),
            name: .boardAppearanceChanged,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(shortcutsDidChange),
            name: .shortcutsDidChange,
            object: nil
        )
    }

    @objc func boardStateChanged() {
        updateBoardMenuItems()
    }

    @objc func boardAppearanceChanged() {
        updateBoardMenuItems()
    }

    @objc func shortcutsDidChange() {
        refreshMenuKeyEquivalents()
        ToolGlobalShortcutRegistry.syncFromShortcutManager()
    }

    func refreshMenuKeyEquivalents() {
        guard let menu = statusBarMenu else { return }
        assignMenuItemTargets(in: menu)

        for item in menu.items {
            switch item.action {
            case #selector(showColorPicker(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .colorPicker)
            case #selector(showLineWidthPicker(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .lineWidthPicker)
            case #selector(enableArrowMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .arrow)
            case #selector(enableLineMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .line)
            case #selector(enablePenMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .pen)
            case #selector(enableHighlighterMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .highlighter)
            case #selector(enableRectangleMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .rectangle)
            case #selector(enableCircleMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .circle)
            case #selector(enableCounterMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .counter)
            case #selector(enableTextMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .text)
            case #selector(enableSelectMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .select)
            case #selector(enableEraserMode(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .eraser)
            case #selector(toggleBoardVisibility(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .toggleBoard)
            case #selector(toggleClickEffects(_:)):
                ShortcutManager.shared.applyToMenuItem(item, tool: .toggleClickEffects)
            default:
                break
            }
        }
    }

    @objc func undo() {
        if let currentScreen = getCurrentScreen(),
            let overlayWindow = overlayWindows[currentScreen],
            overlayWindow.isVisible
        {
            overlayWindow.overlayView.undo()
        }
    }

    @objc func redo() {
        if let currentScreen = getCurrentScreen(),
            let overlayWindow = overlayWindows[currentScreen],
            overlayWindow.isVisible
        {
            overlayWindow.overlayView.redo()
        }
    }

    @objc func clearAllAnnotations() {
        if let currentScreen = getCurrentScreen(),
            let overlayWindow = overlayWindows[currentScreen],
            overlayWindow.isVisible
        {
            overlayWindow.overlayView.clearAll()
        }
    }

    @objc func toggleFadeMode(_ sender: Any?) {
        let isCurrentlyFadeMode = overlayWindows.values.first?.overlayView.fadeMode ?? true

        for window in overlayWindows.values {
            window.overlayView.fadeMode.toggle()
        }

        userDefaults.set(!isCurrentlyFadeMode, forKey: UserDefaults.fadeModeKey)

        updateFadeModeMenuItems(isCurrentlyFadeMode: isCurrentlyFadeMode)

        let text = isCurrentlyFadeMode ? L10n.persistMode : L10n.fadeMode
        let icon = isCurrentlyFadeMode ? "📌" : "⏳"
        for (_, window) in overlayWindows where window.isVisible {
            window.showToggleFeedback(text, icon: icon)
        }
    }

    @objc func showSettings() {
        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let newWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 600),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        newWindow.title = L10n.settingsTitle
        newWindow.isReleasedWhenClosed = false
        newWindow.center()
        newWindow.delegate = self

        let hostingController = NSHostingController(rootView: SettingsView())
        newWindow.contentView = hostingController.view

        self.settingsWindow = newWindow

        newWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window == settingsWindow {
            settingsWindow = nil
        }
    }

    /// Updates the status bar icon by layering a colored circle with a pencil.
    /// - Parameter color: The color to apply to the circle.
    func updateStatusBarIcon(with color: NSColor) {
        let pencilSymbolName = "pencil"
        let iconSize = NSSize(width: 18, height: 18)

        let compositeImage = NSImage(size: iconSize)
        compositeImage.lockFocus()

        // Draw the circle outline
        let circleFrame = NSRect(origin: NSPoint(x: 1, y: 1), size: NSSize(width: 16, height: 16))  // Slight inset for stroke
        let circlePath = NSBezierPath(ovalIn: circleFrame)
        color.setStroke()
        circlePath.lineWidth = 1.5
        circlePath.stroke()

        // Load the pencil image
        guard
            let pencilImage = NSImage(
                systemSymbolName: pencilSymbolName, accessibilityDescription: "Pencil")
        else {
            print("Failed to load system symbol: \(pencilSymbolName)")
            return
        }

        let coloredPencil = pencilImage.copy() as! NSImage
        coloredPencil.lockFocus()
        NSColor.white.set()
        let pencilBounds = NSRect(origin: .zero, size: pencilImage.size)
        pencilBounds.fill(using: .sourceIn)  // Tint the image white
        coloredPencil.unlockFocus()

        // Center and draw the white pencil icon
        let pencilSize = NSSize(width: 11, height: 11)
        let pencilOrigin = NSPoint(
            x: (iconSize.width - pencilSize.width) / 2, y: (iconSize.height - pencilSize.height) / 2
        )
        coloredPencil.draw(
            in: NSRect(origin: pencilOrigin, size: pencilSize),
            from: .zero,
            operation: .sourceOver,
            fraction: 1.0)

        compositeImage.unlockFocus()
        compositeImage.isTemplate = false

        // Set the composite image to the status bar button
        statusItem.button?.image = compositeImage
    }
    
    func setupApplicationMenu() {
        guard let mainMenu = NSApp.mainMenu,
              let appMenuItem = mainMenu.items.first,
              let appMenu = appMenuItem.submenu else {
            return
        }

        for item in appMenu.items {
            if item.title.hasPrefix("About") {
                item.target = self
                item.action = #selector(showAbout)
                break
            }
        }
    }
    
    @objc func showAbout() {
        if aboutWindow == nil {
            let aboutView = AboutView(updaterController: updaterController)
            let hostingController = NSHostingController(rootView: aboutView)
            
            aboutWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 320, height: 400),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            aboutWindow?.contentViewController = hostingController
            aboutWindow?.title = L10n.aboutTitle
            aboutWindow?.isReleasedWhenClosed = false
            aboutWindow?.delegate = self
        }
        
        aboutWindow?.makeKeyAndOrderFront(nil)

        DispatchQueue.main.async {
            self.aboutWindow?.center()
        }

        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc func checkForUpdates() {
        updaterController.checkForUpdates(nil)
    }

    // MARK: - Cursor Highlighting

    private func createCursorHighlightWindow(for screen: NSScreen) -> CursorHighlightWindow {
        let window = CursorHighlightWindow(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.setFrameOrigin(screen.frame.origin)
        return window
    }

    func setupCursorHighlightWindows() {
        for screen in NSScreen.screens {
            let window = createCursorHighlightWindow(for: screen)
            cursorHighlightWindows[screen] = window
            window.updateVisibility()
        }
    }

    func setupGlobalMouseMonitors() {
        // Global monitors - receive events when app is NOT frontmost
        globalMouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        ) { [weak self] event in
            guard let self, self.shouldProcessMouseMove(event) else { return }
            self.handleGlobalMouseMove(event)
        }

        globalMouseClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            self?.handleGlobalMouseDown(event)
        }

        globalMouseUpMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseUp, .rightMouseUp]
        ) { [weak self] event in
            self?.handleGlobalMouseUp(event)
        }

        // Local monitors - receive events when app IS frontmost (e.g., Settings window open)
        // Exclude .mouseMoved — intercepting it while the app is frontmost blocks NSMenu hover tracking.
        localMouseMoveMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        ) { [weak self] event in
            guard let self, self.shouldProcessMouseMove(event) else { return event }
            self.handleGlobalMouseMove(event)
            return event
        }

        localMouseClickMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            self?.handleGlobalMouseDown(event)
            return event
        }

        localMouseUpMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseUp, .rightMouseUp]
        ) { [weak self] event in
            self?.handleGlobalMouseUp(event)
            return event
        }

        // Modifier keys from hotkeys can trigger cursor resets
        localFlagsChangedMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.flagsChanged]
        ) { [weak self] event in
            self?.handleFlagsChanged(event)
            return event
        }
    }

    func handleFlagsChanged(_ event: NSEvent) {
        CursorHighlightManager.shared.updateCursorVisibility()
    }

    func setupCursorHighlightObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(cursorHighlightStateChanged),
            name: .cursorHighlightStateChanged,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(cursorHighlightNeedsUpdate),
            name: .cursorHighlightNeedsUpdate,
            object: nil
        )
    }

    @objc func cursorHighlightNeedsUpdate() {
        triggerCursorHighlightUpdate()
    }

    @objc func cursorHighlightStateChanged() {
        updateAllCursorHighlightWindows()
        CursorHighlightManager.shared.updateCursorVisibility()
        overlayWindows.values.forEach { window in
            window.overlayView.updateCursor()
            window.overlayView.window?.invalidateCursorRects(for: window.overlayView)
        }
    }

    /// Called from OverlayWindow to trigger cursor highlight updates for local mouse events
    func triggerCursorHighlightUpdate() {
        cursorHighlightWindows.values.forEach { $0.highlightView.updateHoldRingPosition() }

        if let currentScreen = getCurrentScreen(),
           let window = cursorHighlightWindows[currentScreen]
        {
            window.startAnimationLoop()
        }
    }

    private func shouldProcessMouseMove(_ event: NSEvent) -> Bool {
        if isStatusMenuOpen || colorPopover?.isShown == true || lineWidthPopover?.isShown == true {
            return false
        }

        if let window = event.window {
            let windowType = String(describing: type(of: window))
            if windowType.contains("Menu") || window.level == .popUpMenu {
                return false
            }
        }

        return true
    }

    func handleGlobalMouseMove(_ event: NSEvent) {
        if RegionZoomController.shared.state == .selecting {
            NSCursor.crosshair.set()
            regionZoomSelectionWindows.values.forEach { $0.refresh() }
            return
        }

        let manager = CursorHighlightManager.shared
        let shouldUpdateSpotlight = manager.shouldShowCursorHighlight
        let shouldUpdateHoldRing = manager.isActive && manager.isMouseDown
        let needsTracking = shouldUpdateSpotlight
            || shouldUpdateHoldRing
            || manager.hasActiveAnimation
            || manager.shouldShowActiveCursorOnAnyScreen()

        guard needsTracking else { return }

        manager.cursorPosition = NSEvent.mouseLocation
        manager.updateCursorVisibility()

        guard shouldUpdateSpotlight || shouldUpdateHoldRing else { return }

        cursorHighlightWindows.values.forEach { window in
            if shouldUpdateSpotlight { window.highlightView.updateSpotlightPosition() }
            if shouldUpdateHoldRing { window.highlightView.updateHoldRingPosition() }
        }

        if let currentScreen = getCurrentScreen(),
           let window = cursorHighlightWindows[currentScreen]
        {
            window.startAnimationLoop()
        }
    }

    func handleGlobalMouseDown(_ event: NSEvent) {
        let manager = CursorHighlightManager.shared
        guard manager.isActive else { return }

        manager.isMouseDown = true
        manager.mouseDownTime = CACurrentMediaTime()
        manager.cursorPosition = NSEvent.mouseLocation

        if let currentScreen = getCurrentScreen(),
           let window = cursorHighlightWindows[currentScreen]
        {
            window.highlightView.updateHoldRingPosition()
            window.startAnimationLoop()
        }
    }

    func handleGlobalMouseUp(_ event: NSEvent) {
        let manager = CursorHighlightManager.shared

        guard manager.isActive else {
            manager.isMouseDown = false
            return
        }

        manager.startReleaseAnimation()
        manager.isMouseDown = false

        cursorHighlightWindows.values.forEach { $0.highlightView.updateHoldRingPosition() }

        if let currentScreen = getCurrentScreen(),
           let window = cursorHighlightWindows[currentScreen]
        {
            window.startAnimationLoop()
        }
    }

    func updateAllCursorHighlightWindows() {
        cursorHighlightWindows.values.forEach { $0.updateVisibility() }
    }

    // MARK: - Localization

    func setupLanguageObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(languageDidChange),
            name: .languageDidChange,
            object: nil
        )
    }

    @objc func languageDidChange() {
        refreshLocalizedMenuItems()
        settingsWindow?.title = L10n.settingsTitle
        aboutWindow?.title = L10n.aboutTitle
    }

    func refreshLocalizedMenuItems() {
        guard let menu = statusBarMenu else { return }
        assignMenuItemTargets(in: menu)

        for item in menu.items {
            switch item.action {
            case #selector(showColorPicker(_:)):
                item.title = L10n.menuColor
            case #selector(showLineWidthPicker(_:)):
                item.title = L10n.menuLineWidth
            case #selector(enableArrowMode(_:)):
                item.title = L10n.toolName(.arrow)
            case #selector(enableLineMode(_:)):
                item.title = L10n.toolName(.line)
            case #selector(enablePenMode(_:)):
                item.title = L10n.toolName(.pen)
            case #selector(enableHighlighterMode(_:)):
                item.title = L10n.toolName(.highlighter)
            case #selector(enableRectangleMode(_:)):
                item.title = L10n.toolName(.rectangle)
            case #selector(enableCircleMode(_:)):
                item.title = L10n.toolName(.circle)
            case #selector(enableCounterMode(_:)):
                item.title = L10n.toolName(.counter)
            case #selector(enableTextMode(_:)):
                item.title = L10n.toolName(.text)
            case #selector(enableSelectMode(_:)):
                item.title = L10n.toolName(.select)
            case #selector(enableEraserMode(_:)):
                item.title = L10n.toolName(.eraser)
            case #selector(clearAllAnnotations):
                item.title = L10n.menuClearAll
            case #selector(undo):
                item.title = L10n.menuUndo
            case #selector(redo):
                item.title = L10n.menuRedo
            case #selector(showSettings):
                item.title = L10n.menuSettings
            case #selector(checkForUpdates):
                item.title = L10n.menuCheckForUpdates
            case #selector(closeOverlay):
                item.title = L10n.menuClose
            case #selector(NSApplication.terminate(_:)):
                item.title = L10n.menuQuit
            default:
                break
            }
        }

        updateCurrentToolMenuItem(to: currentMenuTool)
        updateBoardMenuItems()
        updateClickEffectsMenuItems()
        updateAlwaysOnMenuItems()

        syncDrawingModeMenuItems()
        updateRegionZoomMenuTitleOnly()
    }

    private func syncDrawingModeMenuItems() {
        guard let menu = statusBarMenu else { return }

        let fadeModeActive = overlayWindows.values.first?.overlayView.fadeMode ?? true
        menu.items.first { $0.tag == StatusMenuTag.currentDrawingMode.rawValue }?.title =
            fadeModeActive ? L10n.drawingModeFade : L10n.drawingModePersist
        menu.items.first { $0.action == #selector(toggleFadeMode(_:)) }?.title =
            fadeModeActive ? L10n.persist : L10n.fade
    }

    private func updateRegionZoomMenuTitleOnly() {
        let title: String
        switch RegionZoomController.shared.state {
        case .inactive:
            title = L10n.menuRegionZoom
        case .selecting:
            title = L10n.menuCancelRegionZoom
        case .previewing:
            title = L10n.menuCloseRegionZoom
        }
        updateRegionZoomMenuItem(title: title)
    }

    // MARK: - Region Zoom

    func setupRegionZoom() {
        regionZoomPreviewWindow = RegionZoomPreviewWindow(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 240),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        setupRegionZoomSelectionWindows()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(regionZoomStateChanged),
            name: .regionZoomStateChanged,
            object: nil
        )
    }

    func setupRegionZoomSelectionWindows() {
        for screen in NSScreen.screens {
            let window = RegionZoomSelectionWindow(
                contentRect: screen.frame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false
            )
            window.setFrameOrigin(screen.frame.origin)
            regionZoomSelectionWindows[screen] = window
        }
    }

    @objc func toggleRegionZoom() {
        RegionZoomController.shared.toggle()
    }

    func finishRegionZoomSelection() {
        let controller = RegionZoomController.shared
        guard controller.isValidSelection, let rect = controller.currentSelectionRect else { return }

        let visibleOverlays = overlayWindows.filter(\.value.isVisible)
        visibleOverlays.values.forEach { $0.orderOut(nil) }
        regionZoomPreviewWindow?.orderOut(nil)
        regionZoomSelectionWindows.values.forEach { $0.orderOut(nil) }
        cursorHighlightWindows.values.forEach { $0.orderOut(nil) }

        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))

        Task { @MainActor in
            let image = await RegionZoomCapture.capture(rect)

            visibleOverlays.values.forEach { $0.orderFront(nil) }
            self.cursorHighlightWindows.values.forEach { $0.updateVisibility() }

            controller.completeCapture(image: image, region: rect)
        }
    }

    @objc func regionZoomStateChanged() {
        updateRegionZoomUI()
    }

    private func updateRegionZoomUI() {
        let controller = RegionZoomController.shared

        switch controller.state {
        case .inactive:
            regionZoomSelectionWindows.values.forEach { $0.orderOut(nil) }
            regionZoomPreviewWindow?.orderOut(nil)
            NSCursor.arrow.set()
            updateRegionZoomMenuItem(title: L10n.menuRegionZoom)

        case .selecting:
            regionZoomPreviewWindow?.orderOut(nil)
            regionZoomSelectionWindows.values.forEach { window in
                window.refresh()
                window.makeKeyAndOrderFront(nil)
            }
            NSCursor.crosshair.set()
            updateRegionZoomMenuItem(title: L10n.menuCancelRegionZoom)

        case .previewing:
            regionZoomSelectionWindows.values.forEach { $0.orderOut(nil) }
            if let image = controller.capturedImage, let region = controller.capturedRegion {
                regionZoomPreviewWindow?.show(image: image, in: region)
            }
            updateRegionZoomMenuItem(title: L10n.menuCloseRegionZoom)
        }
    }

    private func updateRegionZoomMenuItem(title: String) {
        guard let menu = statusBarMenu else { return }
        for item in menu.items where item.action == #selector(toggleRegionZoom) {
            item.title = title
            break
        }
    }

    // MARK: - Tool Shortcuts (Carbon global hotkeys + local Esc)

    func setupToolShortcutMonitors() {
        localToolKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53, RegionZoomController.shared.state != .inactive {
                RegionZoomController.shared.cancel()
                return nil
            }
            return event
        }
    }

    func handleGlobalToolShortcut(_ tool: ShortcutKey) {
        guard shouldAcceptGlobalToolShortcut() else { return }

        if toolNeedsOverlay(for: tool), !isAnnotationSessionActive() {
            showOverlay()
        }

        performToolShortcut(tool)
    }

    private func shouldAcceptGlobalToolShortcut() -> Bool {
        if ShortcutManager.shared.isRecordingShortcut {
            return false
        }

        if settingsWindow?.isKeyWindow == true {
            return false
        }

        if colorPopover?.isShown == true || lineWidthPopover?.isShown == true {
            return false
        }

        if ToolShortcutRouting.isTextInputActive() {
            return false
        }

        return true
    }

    private func isAnnotationSessionActive() -> Bool {
        alwaysOnMode
            || overlayWindows.values.contains { $0.isVisible }
            || RegionZoomController.shared.state != .inactive
    }

    private func toolNeedsOverlay(for tool: ShortcutKey) -> Bool {
        switch tool {
        case .colorPicker, .lineWidthPicker, .toggleBoard, .toggleClickEffects:
            false
        default:
            true
        }
    }

    func performToolShortcut(_ tool: ShortcutKey) {
        switch tool {
        case .pen:
            enablePenMode(NSMenuItem())
        case .arrow:
            enableArrowMode(NSMenuItem())
        case .line:
            enableLineMode(NSMenuItem())
        case .highlighter:
            enableHighlighterMode(NSMenuItem())
        case .rectangle:
            enableRectangleMode(NSMenuItem())
        case .circle:
            enableCircleMode(NSMenuItem())
        case .counter:
            enableCounterMode(NSMenuItem())
        case .text:
            enableTextMode(NSMenuItem())
        case .select:
            enableSelectMode(NSMenuItem())
        case .eraser:
            enableEraserMode(NSMenuItem())
        case .colorPicker:
            showColorPicker(nil)
        case .lineWidthPicker:
            showLineWidthPicker(nil)
        case .toggleBoard:
            toggleBoardVisibility(nil)
        case .toggleClickEffects:
            toggleClickEffects(nil)
        }
    }

    func updateCursorHighlightWindowsForScreenChange() {
        // Remove windows for disconnected screens
        cursorHighlightWindows = cursorHighlightWindows.filter { screen, window in
            let exists = NSScreen.screens.contains(screen)
            if !exists {
                window.stopAnimationLoop()
                window.orderOut(nil)
            }
            return exists
        }

        // Add windows for newly connected screens
        for screen in NSScreen.screens where cursorHighlightWindows[screen] == nil {
            let window = createCursorHighlightWindow(for: screen)
            cursorHighlightWindows[screen] = window
            window.updateVisibility()
        }
    }
}
