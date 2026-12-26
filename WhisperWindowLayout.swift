import Foundation

// Frame geometry includes the AppKit title bar. Keep a small margin while
// respecting the visible work area, including the menu bar and Dock.
enum WhisperWindowLayout {
    static func limit(in visible: CGRect) -> CGRect {
        CGRect(x: visible.minX, y: visible.minY,
               width: max(1, visible.width - 16), height: max(1, visible.height - 16))
    }

    static func fit(_ frame: CGRect, in limit: CGRect) -> CGRect {
        let width = min(frame.width, limit.width)
        let height = min(frame.height, limit.height)
        return CGRect(x: max(limit.minX, min(frame.minX, limit.maxX - width)),
                      y: max(limit.minY, min(frame.minY, limit.maxY - height)),
                      width: width, height: height)
    }
}
