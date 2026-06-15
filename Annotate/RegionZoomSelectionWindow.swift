import Cocoa

@MainActor
final class RegionZoomSelectionView: NSView {
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let dimPath = NSBezierPath(rect: bounds)

        if let rect = selectionRectInViewCoordinates() {
            dimPath.append(NSBezierPath(rect: rect))
            dimPath.windingRule = .evenOdd
        }

        NSColor.black.withAlphaComponent(0.35).setFill()
        dimPath.fill()

        guard let rect = selectionRectInViewCoordinates() else { return }

        let border = NSBezierPath(rect: rect)
        border.lineWidth = 2
        NSColor.systemBlue.setStroke()
        border.stroke()
    }

    private func selectionRectInViewCoordinates() -> NSRect? {
        guard let windowFrame = window?.frame,
              let rect = RegionZoomController.shared.currentSelectionRect
        else { return nil }

        return NSRect(
            x: rect.origin.x - windowFrame.origin.x,
            y: windowFrame.height - (rect.origin.y - windowFrame.origin.y) - rect.height,
            width: rect.width,
            height: rect.height
        )
    }

    func refresh() {
        needsDisplay = true
    }
}

@MainActor
final class RegionZoomSelectionWindow: NSPanel {
    private let selectionView = RegionZoomSelectionView()

    override init(
        contentRect: NSRect,
        styleMask style: NSWindow.StyleMask,
        backing backingStoreType: NSWindow.BackingStoreType,
        defer flag: Bool
    ) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: backingStoreType,
            defer: flag
        )

        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = false
        isRestorable = false
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        level = Self.windowLevel()

        selectionView.frame = CGRect(origin: .zero, size: contentRect.size)
        selectionView.autoresizingMask = [.width, .height]
        contentView = selectionView
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        RegionZoomController.shared.beginDrag(at: NSEvent.mouseLocation)
        selectionView.refresh()
    }

    override func mouseDragged(with event: NSEvent) {
        RegionZoomController.shared.updateDrag(to: NSEvent.mouseLocation)
        selectionView.refresh()
    }

    override func mouseUp(with event: NSEvent) {
        AppDelegate.shared?.finishRegionZoomSelection()
        selectionView.refresh()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            RegionZoomController.shared.cancel()
            return
        }
        super.keyDown(with: event)
    }

    func refresh() {
        selectionView.refresh()
    }

    private static func windowLevel() -> NSWindow.Level {
        let levels = [
            CGWindowLevelForKey(.mainMenuWindow),
            CGWindowLevelForKey(.statusWindow),
            CGWindowLevelForKey(.popUpMenuWindow),
            CGWindowLevelForKey(.assistiveTechHighWindow),
            CGWindowLevelForKey(.screenSaverWindow),
        ]
        return NSWindow.Level(rawValue: (levels.map { Int($0) }.max() ?? 0) + 4)
    }
}