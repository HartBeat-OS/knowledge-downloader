import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

@main
struct ScreenshotOutputTests {
    @MainActor
    static func main() async throws {
        let suite = "com.hartbeatos.screenshot-tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        precondition(!ScreenshotOutput.shouldOpenFolder(from: defaults))
        precondition(ScreenshotOutput.restoredFormats(from: defaults) == [.png])
        ScreenshotOutput.rememberOpenFolder(true, in: defaults)
        precondition(ScreenshotOutput.shouldOpenFolder(from: UserDefaults(suiteName: suite)!))
        ScreenshotOutput.rememberOpenFolder(false, in: defaults)
        precondition(!ScreenshotOutput.shouldOpenFolder(from: UserDefaults(suiteName: suite)!))
        ScreenshotOutput.rememberFormats([.jpg, .transparent], in: defaults)
        precondition(ScreenshotOutput.restoredFormats(from: UserDefaults(suiteName: suite)!) == [.jpg, .transparent])
        ScreenshotOutput.rememberFormats([], in: defaults)
        precondition(ScreenshotOutput.restoredFormats(from: defaults) == [.jpg, .transparent])

        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("screenshot-output-tests-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root) }
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 2, pixelsHigh: 2,
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        for y in 0..<2 {
            for x in 0..<2 { bitmap.setColor(.red, atX: x, y: y) }
        }
        let original = bitmap.cgImage!
        let png = try ScreenshotImageCodec.encode(original)
        let jpg = try ScreenshotImageCodec.encode(original, jpeg: true)
        precondition(!ScreenshotImageCodec.hasUsableTransparency(original))
        bitmap.setColor(.clear, atX: 0, y: 0)
        bitmap.setColor(.clear, atX: 1, y: 0)
        let transparent = try ScreenshotImageCodec.encodeTransparent(bitmap.cgImage!, width: 2, height: 2)
        let decodedTransparent = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(transparent as CFData, nil)!, 0, nil)!
        precondition(ScreenshotImageCodec.hasUsableTransparency(decodedTransparent))
        for y in 0..<2 {
            for x in 0..<2 { bitmap.setColor(.clear, atX: x, y: y) }
        }
        precondition(!ScreenshotImageCodec.hasUsableTransparency(bitmap.cgImage!))
        board.clearContents()
        precondition(board.setString("previous clipboard", forType: .string))
        precondition(!ScreenshotOutput.copyPNG(Data(), to: board))
        precondition(board.string(forType: .string) == "previous clipboard")
        let all = ScreenshotOutput.Format.allCases
        for mask in 1..<8 {
            let formats = Set(all.enumerated().filter { mask & (1 << $0.offset) != 0 }.map { $0.element })
            let stem = "capture-\(mask)"
            let expected = all.filter { formats.contains($0) }
            let result = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: stem,
                formats: formats, openFolderAfterCapture: mask == 7, encodeJPG: {
                    precondition(formats.contains(.jpg)); return jpg
                }, encodeTransparent: {
                    precondition(formats.contains(.transparent)); return transparent
                }, copy: { data in
                    for format in expected {
                        precondition(FileManager.default.fileExists(atPath: root.appendingPathComponent(stem + format.suffix).path))
                    }
                    return ScreenshotOutput.copyPNG(data, to: board)
                })
            precondition(result.formats == expected && result.urls.count == formats.count)
            precondition(result.failures.isEmpty && result.copiedToClipboard)
            precondition(board.data(forType: .png) == png && board.string(forType: .fileURL) == nil)
            for format in all {
                let url = root.appendingPathComponent(stem + format.suffix)
                precondition(FileManager.default.fileExists(atPath: url.path) == formats.contains(format))
                if formats.contains(format) {
                    let data = try Data(contentsOf: url)
                    precondition(data == (format == .png ? png : format == .jpg ? jpg : transparent))
                    let source = CGImageSourceCreateWithData(data as CFData, nil)!
                    let type = CGImageSourceGetType(source)! as String
                    precondition(type == (format == .jpg ? UTType.jpeg.identifier : UTType.png.identifier))
                    let image = CGImageSourceCreateImageAtIndex(source, 0, nil)!
                    precondition(image.width == 2 && image.height == 2)
                }
            }
            var opens = 0
            let opened = result.openDestinationIfRequested { folder in
                precondition(folder == root && board.data(forType: .png) == png)
                opens += 1
                return true
            }
            precondition(opens == (mask == 7 ? 1 : 0))
            precondition(opened == (mask == 7 ? true : nil))
        }
        let partial = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "partial",
            formats: [.png, .jpg, .transparent], openFolderAfterCapture: true,
            encodeJPG: { jpg }, encodeTransparent: { throw ScreenshotImageError.noForeground },
            copy: { ScreenshotOutput.copyPNG($0, to: board) })
        precondition(partial.formats == [.png, .jpg] && partial.failures.count == 1 && partial.copiedToClipboard)
        precondition(board.data(forType: .png) == png)
        precondition(!FileManager.default.fileExists(atPath: root.appendingPathComponent("partial-BG-Transparent.png").path))
        precondition(partial.openDestinationIfRequested { _ in false } == false)
        let before = board.changeCount
        let invalid: [(URL, String, Set<ScreenshotOutput.Format>)] = [
            (root, "capture-1", [.png]), (root.appendingPathComponent("missing"), "failed", [.png]),
            (root, "empty", []), (root, "no-mask", [.transparent])
        ]
        for (folder, stem, formats) in invalid {
            do {
                _ = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: folder, stem: stem,
                    formats: formats, openFolderAfterCapture: true,
                    encodeJPG: { jpg }, encodeTransparent: { throw ScreenshotImageError.noForeground },
                    copy: { _ in preconditionFailure("Failed save must not copy") })
                preconditionFailure("Expected save failure")
            } catch {}
        }
        precondition(board.changeCount == before && board.data(forType: .png) == png)
        precondition((try? Data(contentsOf: root.appendingPathComponent("capture-1.png"))) == png)
        let copyFailed = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "copy-failed",
            formats: [.jpg], openFolderAfterCapture: true,
            encodeJPG: { jpg }, encodeTransparent: { transparent }, copy: { _ in false })
        precondition(!copyFailed.copiedToClipboard && copyFailed.formats == [.jpg])
        precondition(copyFailed.openDestinationIfRequested { $0 == root } == true)
        precondition((try? Data(contentsOf: root.appendingPathComponent("copy-failed.jpg"))) == jpg)
        print("Screenshot output tests passed (all seven format combinations, persisted options, native PNG and JPG, transparent alpha and canvas, original clipboard, Finder ordering, partial failure, no overwrite, failed save and copy).")
    }
}
