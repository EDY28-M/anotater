import Cocoa

@MainActor
final class RegionZoomPreviewView: NSView {
    var image: NSImage? {
        didSet {
            zoomScale = 1.0
            panOffset = .zero
            needsDisplay = true
        }
    }

    var zoomScale: CGFloat = 1.0 {
        didSet {
            panOffset = clampedPanOffset(panOffset)
            needsDisplay = true
        }
    }

    var panOffset: NSPoint = .zero {
        didSet { needsDisplay = true }
    }

    private var isPanning = false
    private var panAnchor = NSPoint.zero

    override var isFlipped: Bool { true }

    override func resetCursorRects() {
        super.resetCursorRects()
        if zoomScale > 1.0 {
            addCursorRect(bounds, cursor: .openHand)
        } else {
            addCursorRect(bounds, cursor: .arrow)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.9).setFill()
        dirtyRect.fill()

        guard let image else { return }

        let drawRect = imageDrawRect()
        image.draw(
            in: drawRect,
            from: .zero,
            operation: .copy,
            fraction: 1.0,
            respectFlipped: true,
            hints: nil
        )

        let border = NSBezierPath(rect: bounds.insetBy(dx: 1, dy: 1))
        border.lineWidth = 2
        NSColor.white.withAlphaComponent(0.9).setStroke()
        border.stroke()
    }

    private func imageDrawRect() -> NSRect {
        guard let image else { return .zero }

        let scaledSize = NSSize(
            width: image.size.width * zoomScale,
            height: image.size.height * zoomScale
        )
        let clamped = clampedPanOffset(panOffset)

        return NSRect(
            x: (bounds.width - scaledSize.width) / 2 + clamped.x,
            y: (bounds.height - scaledSize.height) / 2 + clamped.y,
            width: scaledSize.width,
            height: scaledSize.height
        )
    }

    private func clampedPanOffset(_ offset: NSPoint) -> NSPoint {
        guard let image else { return .zero }

        let scaledW = image.size.width * zoomScale
        let scaledH = image.size.height * zoomScale
        var x = offset.x
        var y = offset.y

        if scaledW > bounds.width {
            let limit = (scaledW - bounds.width) / 2
            x = min(max(x, -limit), limit)
        } else {
            x = 0
        }

        if scaledH > bounds.height {
            let limit = (scaledH - bounds.height) / 2
            y = min(max(y, -limit), limit)
        } else {
            y = 0
        }

        return NSPoint(x: x, y: y)
    }

    override func scrollWheel(with event: NSEvent) {
        let delta = event.scrollingDeltaY
        guard delta != 0 else { return }

        if delta > 0 {
            zoomScale = min(zoomScale + RegionZoomController.zoomStep, RegionZoomController.maxZoomScale)
        } else {
            zoomScale = max(zoomScale - RegionZoomController.zoomStep, RegionZoomController.minZoomScale)
        }

        window?.invalidateCursorRects(for: self)
    }

    override func mouseDown(with event: NSEvent) {
        guard image != nil, zoomScale > 1.0 else { return }
        isPanning = true
        panAnchor = event.locationInWindow
        NSCursor.closedHand.set()
    }

    override func mouseDragged(with event: NSEvent) {
        guard isPanning else { return }

        let current = event.locationInWindow
        var next = NSPoint(
            x: panOffset.x + (current.x - panAnchor.x),
            y: panOffset.y - (current.y - panAnchor.y)
        )
        panAnchor = current
        panOffset = clampedPanOffset(next)
    }

    override func mouseUp(with event: NSEvent) {
        isPanning = false
        if zoomScale > 1.0 {
            NSCursor.openHand.set()
        } else {
            NSCursor.arrow.set()
        }
    }
}

@MainActor
final class RegionZoomPreviewWindow: NSPanel {
    private let previewView = RegionZoomPreviewView()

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
        hasShadow = true
        ignoresMouseEvents = false
        isRestorable = false
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        level = Self.windowLevel()

        previewView.frame = CGRect(origin: .zero, size: contentRect.size)
        previewView.autoresizingMask = [.width, .height]
        contentView = previewView
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    func show(image: NSImage, in region: CGRect) {
        previewView.image = image
        previewView.zoomScale = 1.0
        previewView.panOffset = .zero
        setFrame(region, display: true)
        makeKeyAndOrderFront(nil)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            RegionZoomController.shared.deactivate()
            return
        }
        super.keyDown(with: event)
    }

    private static func windowLevel() -> NSWindow.Level {
        let levels = [
            CGWindowLevelForKey(.mainMenuWindow),
            CGWindowLevelForKey(.statusWindow),
            CGWindowLevelForKey(.popUpMenuWindow),
            CGWindowLevelForKey(.assistiveTechHighWindow),
            CGWindowLevelForKey(.screenSaverWindow),
        ]
        return NSWindow.Level(rawValue: (levels.map { Int($0) }.max() ?? 0) + 5)
    }
}