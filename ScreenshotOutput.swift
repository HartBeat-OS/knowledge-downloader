import AppKit
import Foundation

/// Persist the image first, then publish exactly the same bytes to the clipboard.
@MainActor
enum ScreenshotOutput {
    struct Result {
        let url: URL
        let copiedToClipboard: Bool
    }

    static func savePNG(_ png: Data, to target: URL, copy: (Data) -> Bool) throws -> Result {
        // A failed save must never disturb the user's clipboard.
        try png.write(to: target, options: .withoutOverwriting)
        return Result(url: target, copiedToClipboard: copy(png))
    }

    static func copyPNG(_ png: Data, to pasteboard: NSPasteboard) -> Bool {
        guard !png.isEmpty else { return false }
        let item = NSPasteboardItem()
        // Prepare actual image bytes before replacing the previous contents.
        guard item.setData(png, forType: .png) else { return false }
        pasteboard.clearContents()
        return pasteboard.writeObjects([item])
    }
}
