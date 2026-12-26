import Foundation
import CoreGraphics

// Frame geometry includes the AppKit title bar. Keep a small margin while
// respecting the visible work area, including the menu bar and Dock.
// Use the imported C struct fields and initializers rather than SDK-dependent
// CGRect convenience extensions in this standalone native-test compilation.
enum WhisperWindowLayout {
    static func limit(in visible: CGRect) -> CGRect {
        CGRect(origin: visible.origin,
               size: CGSize(width: max(1, visible.size.width - 16),
                            height: max(1, visible.size.height - 16)))
    }

    static func fit(_ frame: CGRect, in limit: CGRect) -> CGRect {
        let width = min(frame.size.width, limit.size.width)
        let height = min(frame.size.height, limit.size.height)
        let x = max(limit.origin.x, min(frame.origin.x, limit.origin.x + limit.size.width - width))
        let y = max(limit.origin.y, min(frame.origin.y, limit.origin.y + limit.size.height - height))
        return CGRect(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
    }
}
