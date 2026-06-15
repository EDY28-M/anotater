import Cocoa

enum RegionZoomState {
    case inactive
    case selecting
    case previewing
}

@MainActor
final class RegionZoomController {
    static let shared = RegionZoomController()

    private(set) var state: RegionZoomState = .inactive
    private(set) var capturedImage: NSImage?
    private(set) var capturedRegion: CGRect?

    var selectionStart: NSPoint?
    var selectionEnd: NSPoint?

    static let minimumSelectionSize: CGFloat = 32
    static let minZoomScale: CGFloat = 1.0
    static let maxZoomScale: CGFloat = 5.0
    static let zoomStep: CGFloat = 0.15

    var currentSelectionRect: CGRect? {
        guard let start = selectionStart, let end = selectionEnd else { return nil }
        return normalizedRect(from: start, to: end)
    }

    func toggle() {
        switch state {
        case .inactive:
            beginSelection()
        case .selecting, .previewing:
            deactivate()
        }
    }

    func beginSelection() {
        state = .selecting
        selectionStart = nil
        selectionEnd = nil
        capturedImage = nil
        capturedRegion = nil
        notifyChange()
    }

    func beginDrag(at point: NSPoint) {
        selectionStart = point
        selectionEnd = point
        notifyChange()
    }

    func updateDrag(to point: NSPoint) {
        selectionEnd = point
        notifyChange()
    }

    func completeCapture(image: NSImage?, region: CGRect) {
        guard let image else {
            deactivate()
            return
        }

        capturedRegion = region
        capturedImage = image
        selectionStart = nil
        selectionEnd = nil
        state = .previewing
        notifyChange()
    }

    var isValidSelection: Bool {
        guard let rect = currentSelectionRect else { return false }
        return rect.width >= Self.minimumSelectionSize && rect.height >= Self.minimumSelectionSize
    }

    func cancel() {
        deactivate()
    }

    func deactivate() {
        state = .inactive
        selectionStart = nil
        selectionEnd = nil
        capturedImage = nil
        capturedRegion = nil
        notifyChange()
    }

    func normalizedRect(from start: NSPoint, to end: NSPoint) -> CGRect {
        CGRect(
            x: min(start.x, end.x),
            y: min(start.y, end.y),
            width: abs(end.x - start.x),
            height: abs(end.y - start.y)
        )
    }

    private func notifyChange() {
        NotificationCenter.default.post(name: .regionZoomStateChanged, object: nil)
    }
}

extension Notification.Name {
    static let regionZoomStateChanged = Notification.Name("RegionZoomStateChanged")
}