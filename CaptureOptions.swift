import Foundation
import CoreGraphics

enum CaptureMode: String, Hashable {
    case region
    case fullScreen = "full-screen"
    case window
}

/// Per-recording choices. New selections never inherit cursor or microphone capture.
struct CaptureOptions: Equatable {
    var mode: CaptureMode = .region
    var includesCursor = false
    var includesMicrophone = false

    var shouldCrop: Bool { mode == .region }

    func isValid(region: CGRect, displayBounds: CGRect) -> Bool {
        // Use the imported C structure's stored coordinates. A standalone swiftc
        // build must not depend on CGRect convenience members re-exported by AppKit.
        let x = Double(region.origin.x), y = Double(region.origin.y)
        let w = Double(region.size.width), h = Double(region.size.height)
        let bx = Double(displayBounds.origin.x), by = Double(displayBounds.origin.y)
        let bw = Double(displayBounds.size.width), bh = Double(displayBounds.size.height)
        let values = [x, y, w, h, bx, by, bw, bh, x + w, y + h, bx + bw, by + bh]
        guard mode != .window, values.allSatisfy({ $0.isFinite }),
              w >= 16, h >= 16, bw >= 16, bh >= 16,
              x >= bx, y >= by, x + w <= bx + bw, y + h <= by + bh else { return false }
        // Full-screen recording must exactly match the selected display.
        return shouldCrop || (x == bx && y == by && w == bw && h == bh)
    }
}

/// Image-only capture retains the selected display's backing-pixel resolution.
/// Reject invalid/stale areas, instead of silently falling back to the full screen.
struct ScreenshotGeometry {
    let width: Int
    let height: Int
    let sourceRect: CGRect?

    init?(mode: CaptureMode, region: CGRect, displayBounds: CGRect, scale: CGFloat) {
        let options = CaptureOptions(mode: mode)
        guard options.isValid(region: region, displayBounds: displayBounds),
              scale.isFinite, scale > 0,
              let width = Int(exactly: (Double(region.size.width) * Double(scale)).rounded()),
              let height = Int(exactly: (Double(region.size.height) * Double(scale)).rounded()),
              width > 0, height > 0 else { return nil }
        self.width = width
        self.height = height
        self.sourceRect = options.shouldCrop ? region : nil
    }
}
