import AppKit
import Foundation

/// Persist the image first, then publish exactly the same bytes to the clipboard.
@MainActor
enum ScreenshotOutput {
    private static let openFolderPreferenceKey = "hartbeatScreenshotOpenDestinationFolder"

    static func shouldOpenFolder(from defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: openFolderPreferenceKey)
    }

    static func rememberOpenFolder(_ enabled: Bool, in defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: openFolderPreferenceKey)
    }

    struct Result {
        let url: URL
        let copiedToClipboard: Bool
        let openFolderAfterCapture: Bool

        /// Invoke only after a successful save and after the capture window is restored.
        /// nil means the user did not request Finder; false means Finder could not open.
        func openDestinationIfRequested(using open: (URL) -> Bool) -> Bool? {
            guard openFolderAfterCapture else { return nil }
            return open(url.deletingLastPathComponent())
        }
    }

    static func savePNG(_ png: Data, to target: URL, openFolderAfterCapture: Bool = false,
                        copy: (Data) -> Bool) throws -> Result {
        // A failed save must never disturb the user's clipboard.
        try png.write(to: target, options: .withoutOverwriting)
        return Result(url: target, copiedToClipboard: copy(png),
                      openFolderAfterCapture: openFolderAfterCapture)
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
