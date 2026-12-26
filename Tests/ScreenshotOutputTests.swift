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
        precondition(!ScreenshotOutput.shouldCopyToClipboard(from: defaults))
        ScreenshotOutput.rememberCopyToClipboard(true, in: defaults)
        precondition(ScreenshotOutput.shouldCopyToClipboard(from: UserDefaults(suiteName: suite)!))
        precondition(!ScreenshotOutput.shouldOpenFolder(from: defaults))
        ScreenshotOutput.rememberCopyToClipboard(false, in: defaults)
        precondition(!ScreenshotOutput.shouldCopyToClipboard(from: UserDefaults(suiteName: suite)!))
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
        // An explicit sRGB premultiplied RGBA fixture avoids NSBitmapImageRep's
        // device-dependent color space and ambiguous alpha when setColor is used.
        func fixture(_ bytes: [UInt8]) -> CGImage {
            let provider = CGDataProvider(data: Data(bytes) as CFData)!
            return CGImage(width: 2, height: 2, bitsPerComponent: 8, bitsPerPixel: 32,
                bytesPerRow: 8, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue |
                    CGBitmapInfo.byteOrder32Big.rawValue), provider: provider,
                decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
        }
        let red: [UInt8] = [255, 0, 0, 255]
        let clear: [UInt8] = [0, 0, 0, 0]
        let original = fixture(red + red + red + red)
        let png = try ScreenshotImageCodec.encode(original)
        let jpg = try ScreenshotImageCodec.encode(original, jpeg: true)
        precondition(!ScreenshotImageCodec.hasUsableTransparency(original))
        let masked = fixture(clear + clear + red + red)
        precondition(ScreenshotImageCodec.hasUsableTransparency(masked))
        let transparent = try ScreenshotImageCodec.encodeTransparent(masked, width: 2, height: 2)
        let decodedTransparent = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(transparent as CFData, nil)!, 0, nil)!
        precondition(ScreenshotImageCodec.hasUsableTransparency(decodedTransparent))
        precondition(!ScreenshotImageCodec.hasUsableTransparency(fixture(clear + clear + clear + clear)))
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
                formats: formats, openFolderAfterCapture: mask == 7, copyToClipboardAfterCapture: true, encodeJPG: {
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
            precondition(result.failures.isEmpty && result.copyRequested && result.copiedToClipboard)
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
        // The disabled option must preserve existing text AND changeCount,
        // for every format combination, including when Finder is requested.
        for mask in 1..<8 {
            board.clearContents()
            precondition(board.setString("preserve this clipboard", forType: .string))
            let before = board.changeCount
            let formats = Set(all.enumerated().filter { mask & (1 << $0.offset) != 0 }.map { $0.element })
            let result = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "no-copy-\(mask)",
                formats: formats, openFolderAfterCapture: mask % 2 == 0,
                encodeJPG: { jpg }, encodeTransparent: { transparent },
                copy: { _ in preconditionFailure("Disabled clipboard option must never invoke copy") })
            precondition(!result.copyRequested && !result.copiedToClipboard)
            precondition(result.failures.isEmpty && result.urls.count == formats.count)
            precondition(board.changeCount == before && board.string(forType: .string) == "preserve this clipboard")
            precondition(board.data(forType: .png) == nil)
            let opened = result.openDestinationIfRequested { folder in
                precondition(folder == root && board.changeCount == before)
                return true
            }
            precondition(opened == (mask % 2 == 0 ? true : nil))
        }
        let partial = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "partial",
            formats: [.png, .jpg, .transparent], openFolderAfterCapture: true, copyToClipboardAfterCapture: true,
            encodeJPG: { jpg }, encodeTransparent: { throw ScreenshotImageError.noForeground },
            copy: { ScreenshotOutput.copyPNG($0, to: board) })
        precondition(partial.formats == [.png, .jpg] && partial.failures.count == 1 && partial.copyRequested && partial.copiedToClipboard)
        precondition(board.data(forType: .png) == png)
        precondition(!FileManager.default.fileExists(atPath: root.appendingPathComponent("partial-BG-Transparent.png").path))
        precondition(partial.openDestinationIfRequested { _ in false } == false)
        let existing = root.appendingPathComponent("capture-1.png")
        let former = try Data(contentsOf: existing)
        let repeated = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "capture-1",
            formats: [.png], encodeJPG: { jpg }, encodeTransparent: { transparent }, copy: { _ in false })
        precondition(repeated.urls.first?.lastPathComponent == "capture-1 (2).png")
        precondition(try! Data(contentsOf: existing) == former)
        try jpg.write(to: root.appendingPathComponent("Readable.JPG"))
        let variants = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "Readable",
            formats: [.png, .transparent], encodeJPG: { jpg }, encodeTransparent: { transparent }, copy: { _ in false })
        precondition(variants.urls.map(\.lastPathComponent) == ["Readable (2).png", "Readable (2)-BG-Transparent.png"])
        let third = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "Readable",
            formats: [.jpg], encodeJPG: { jpg }, encodeTransparent: { transparent }, copy: { _ in false })
        precondition(third.urls.first?.lastPathComponent == "Readable (3).jpg")
        precondition(try! Data(contentsOf: root.appendingPathComponent("Readable.JPG")) == jpg)
        let before = board.changeCount
        let invalid: [(URL, String, Set<ScreenshotOutput.Format>)] = [
            (root.appendingPathComponent("missing"), "failed", [.png]),
            (root, "empty", []), (root, "no-mask", [.transparent])
        ]
        for (folder, stem, formats) in invalid {
            do {
                _ = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: folder, stem: stem,
                    formats: formats, openFolderAfterCapture: true, copyToClipboardAfterCapture: true,
                    encodeJPG: { jpg }, encodeTransparent: { throw ScreenshotImageError.noForeground },
                    copy: { _ in preconditionFailure("Failed save must not copy") })
                preconditionFailure("Expected save failure")
            } catch {}
        }
        precondition(board.changeCount == before && board.data(forType: .png) == png)
        precondition((try? Data(contentsOf: root.appendingPathComponent("capture-1.png"))) == png)
        let copyFailed = try await ScreenshotOutput.saveOutputs(originalPNG: png, in: root, stem: "copy-failed",
            formats: [.jpg], openFolderAfterCapture: true, copyToClipboardAfterCapture: true,
            encodeJPG: { jpg }, encodeTransparent: { transparent }, copy: { _ in false })
        precondition(copyFailed.copyRequested && !copyFailed.copiedToClipboard && copyFailed.formats == [.jpg])
        precondition(copyFailed.openDestinationIfRequested { $0 == root } == true)
        precondition((try? Data(contentsOf: root.appendingPathComponent("copy-failed.jpg"))) == jpg)
        print("Screenshot output tests passed (all seven format combinations with copy on and off, clipboard preservation, persisted independent options, native PNG and JPG, transparent alpha and canvas, original clipboard, Finder ordering, partial failure, no overwrite, failed save and copy).")
    }
}
