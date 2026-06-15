import Cocoa
import ScreenCaptureKit

enum RegionZoomCapture {
    @MainActor
    static func capture(_ cocoaGlobalRect: CGRect) async -> NSImage? {
        guard cocoaGlobalRect.width > 0, cocoaGlobalRect.height > 0 else { return nil }
        guard let screen = screenFor(rect: cocoaGlobalRect) else { return nil }

        if let image = await captureWithScreenCaptureKit(cocoaGlobalRect, on: screen) {
            return image
        }

        return captureWithCGWindow(cocoaGlobalRect, on: screen)
    }

    static func screenFor(rect: CGRect) -> NSScreen? {
        NSScreen.screens.first { $0.frame.intersects(rect) }
    }

    static func displayID(for screen: NSScreen) -> CGDirectDisplayID? {
        screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }

    /// Converts a Cocoa global rect to display-local `sourceRect` (origin top-left, points).
    static func sourceRectForDisplay(
        cocoaGlobalRect: CGRect,
        screen: NSScreen
    ) -> CGRect {
        let screenFrame = screen.frame
        let localX = cocoaGlobalRect.origin.x - screenFrame.origin.x
        let localY = cocoaGlobalRect.origin.y - screenFrame.origin.y

        return CGRect(
            x: localX,
            y: screenFrame.height - localY - cocoaGlobalRect.height,
            width: cocoaGlobalRect.width,
            height: cocoaGlobalRect.height
        )
    }

    @MainActor
    static func captureWithScreenCaptureKit(
        _ cocoaGlobalRect: CGRect,
        on screen: NSScreen
    ) async -> NSImage? {
        guard let displayID = displayID(for: screen) else { return nil }

        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first(where: { $0.displayID == displayID }) else {
                return nil
            }

            let ownWindows = content.windows.filter {
                $0.owningApplication?.bundleIdentifier == Bundle.main.bundleIdentifier
            }
            let filter = SCContentFilter(display: display, excludingWindows: ownWindows)

            let config = SCStreamConfiguration()
            let scale = screen.backingScaleFactor
            let sourceRect = sourceRectForDisplay(cocoaGlobalRect: cocoaGlobalRect, screen: screen)

            config.sourceRect = sourceRect
            config.width = Int(cocoaGlobalRect.width * scale)
            config.height = Int(cocoaGlobalRect.height * scale)
            config.pixelFormat = kCVPixelFormatType_32BGRA
            config.scalesToFit = false
            config.showsCursor = false

            let cgImage: CGImage? = await withCheckedContinuation { continuation in
                SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) { image, _ in
                    continuation.resume(returning: image)
                }
            }

            guard let cgImage else { return nil }
            return NSImage(
                cgImage: cgImage,
                size: NSSize(width: cocoaGlobalRect.width, height: cocoaGlobalRect.height)
            )
        } catch {
            return nil
        }
    }

    static func captureWithCGWindow(_ cocoaGlobalRect: CGRect, on screen: NSScreen) -> NSImage? {
        let globalMaxY = NSScreen.screens.map(\.frame.maxY).max() ?? screen.frame.maxY
        let captureRect = CGRect(
            x: cocoaGlobalRect.origin.x,
            y: globalMaxY - cocoaGlobalRect.origin.y - cocoaGlobalRect.height,
            width: cocoaGlobalRect.width,
            height: cocoaGlobalRect.height
        )

        guard let cgImage = CGWindowListCreateImage(
            captureRect,
            .optionOnScreenOnly,
            kCGNullWindowID,
            .bestResolution
        ) else {
            return nil
        }

        return NSImage(
            cgImage: cgImage,
            size: NSSize(width: cocoaGlobalRect.width, height: cocoaGlobalRect.height)
        )
    }
}