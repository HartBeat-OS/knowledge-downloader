import AppKit
import Foundation

/// Save selected derivatives of one capture, optionally copying its original lossless PNG.
@MainActor
enum ScreenshotOutput {
    private static let openFolderPreferenceKey = "hartbeatScreenshotOpenDestinationFolder"
    private static let copyPreferenceKey = "hartbeatScreenshotAutomaticallyCopyToClipboard"
    private static let formatPreferenceKey = "hartbeatScreenshotFormats"

    enum Format: String, CaseIterable, Hashable {
        case png, jpg, transparent
        var suffix: String {
            switch self {
            case .png: return ".png"
            case .jpg: return ".jpg"
            case .transparent: return "-BG-Transparent.png"
            }
        }
        var label: String {
            switch self {
            case .png: return "PNG"
            case .jpg: return "JPG"
            case .transparent: return "Transparent PNG"
            }
        }
    }

    static func restoredFormats(from defaults: UserDefaults = .standard) -> Set<Format> {
        let stored = Set((defaults.stringArray(forKey: formatPreferenceKey) ?? []).compactMap(Format.init(rawValue:)))
        return stored.isEmpty ? [.png] : stored
    }

    static func rememberFormats(_ formats: Set<Format>, in defaults: UserDefaults = .standard) {
        guard !formats.isEmpty else { return }
        defaults.set(Format.allCases.filter { formats.contains($0) }.map(\.rawValue), forKey: formatPreferenceKey)
    }

    static func shouldOpenFolder(from defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: openFolderPreferenceKey)
    }

    static func rememberOpenFolder(_ enabled: Bool, in defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: openFolderPreferenceKey)
    }

    static func shouldCopyToClipboard(from defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: copyPreferenceKey)
    }

    static func rememberCopyToClipboard(_ enabled: Bool, in defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: copyPreferenceKey)
    }

    struct Result {
        let urls: [URL]
        let formats: [Format]
        let failures: [String]
        let copyRequested: Bool
        let copiedToClipboard: Bool
        let openFolderAfterCapture: Bool

        /// nil means the user did not request Finder; false means Finder could not open.
        func openDestinationIfRequested(using open: (URL) -> Bool) -> Bool? {
            guard openFolderAfterCapture, let first = urls.first else { return nil }
            return open(first.deletingLastPathComponent())
        }
    }

    static func saveOutputs(originalPNG: Data, in folder: URL, stem: String,
                            formats: Set<Format>, openFolderAfterCapture: Bool = false,
                            copyToClipboardAfterCapture: Bool = false,
                            encodeJPG: () throws -> Data, encodeTransparent: () async throws -> Data,
                            copy: (Data) -> Bool) async throws -> Result {
        guard !formats.isEmpty else { throw ScreenshotImageError.noFormat }
        guard !originalPNG.isEmpty else { throw ScreenshotImageError.cannotEncode("original PNG") }
        var urls: [URL] = []
        var savedFormats: [Format] = []
        var failures: [String] = []
        var encoded: [(Format, Data)] = []
        // Finish potentially asynchronous encoding before choosing the stem.
        // Allocation and writes then run without suspension on the MainActor,
        // so simultaneous captures in this process cannot share a stem.
        for format in Format.allCases where formats.contains(format) {
            do {
                let data: Data
                switch format {
                case .png: data = originalPNG
                case .jpg: data = try encodeJPG()
                case .transparent: data = try await encodeTransparent()
                }
                guard !data.isEmpty else { throw ScreenshotImageError.cannotEncode(format.label) }
                encoded.append((format, data))
            } catch {
                failures.append("\(format.label): \(error.localizedDescription)")
            }
        }
        guard !encoded.isEmpty else { throw ScreenshotImageError.allOutputsFailed(failures) }
        let safeStem = try LibraryDestination.nextImageStem(in: folder, base: stem,
                                                           suffixes: Format.allCases.map(\.suffix))
        for (format, data) in encoded {
            do {
                let target = folder.appendingPathComponent(safeStem + format.suffix, isDirectory: false)
                try data.write(to: target, options: .withoutOverwriting)
                urls.append(target)
                savedFormats.append(format)
            } catch {
                failures.append("\(format.label): \(error.localizedDescription)")
            }
        }
        // No saved output means no clipboard change or Finder opening.
        guard !urls.isEmpty else { throw ScreenshotImageError.allOutputsFailed(failures) }
        return Result(urls: urls, formats: savedFormats, failures: failures,
                      copyRequested: copyToClipboardAfterCapture,
                      copiedToClipboard: copyToClipboardAfterCapture && copy(originalPNG),
                      openFolderAfterCapture: openFolderAfterCapture)
    }

    static func copyPNG(_ png: Data, to pasteboard: NSPasteboard) -> Bool {
        guard !png.isEmpty else { return false }
        let item = NSPasteboardItem()
        guard item.setData(png, forType: .png) else { return false }
        pasteboard.clearContents()
        return pasteboard.writeObjects([item])
    }
}
