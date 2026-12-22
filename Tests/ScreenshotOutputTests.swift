import AppKit
import Foundation

@main
struct ScreenshotOutputTests {
    @MainActor
    static func main() throws {
        // The tests never touch the general pasteboard or capture the screen.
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
        let png = bitmap.representation(using: .png, properties: [:])!
        board.clearContents()
        precondition(board.setString("previous clipboard", forType: .string))
        precondition(!ScreenshotOutput.copyPNG(Data(), to: board))
        precondition(board.string(forType: .string) == "previous clipboard")

        let first = root.appendingPathComponent("first.png")
        let result = try ScreenshotOutput.savePNG(png, to: first) { data in
            precondition((try? Data(contentsOf: first)) == data, "Save must precede copy")
            return ScreenshotOutput.copyPNG(data, to: board)
        }
        precondition(result.url == first && result.copiedToClipboard)
        precondition(board.data(forType: .png) == png)
        precondition(board.string(forType: .fileURL) == nil)
        let decoded = NSBitmapImageRep(data: board.data(forType: .png)!)
        precondition(decoded?.pixelsWide == 2 && decoded?.pixelsHigh == 2)

        let before = board.changeCount
        for invalidTarget in [first, root.appendingPathComponent("missing/failed.png")] {
            do {
                _ = try ScreenshotOutput.savePNG(png, to: invalidTarget) { _ in
                    preconditionFailure("Failed save must never copy")
                }
                preconditionFailure("Expected save error")
            } catch {}
        }
        precondition(board.changeCount == before && board.data(forType: .png) == png)
        precondition((try? Data(contentsOf: first)) == png)

        let second = root.appendingPathComponent("second.png")
        let failedCopy = try ScreenshotOutput.savePNG(png, to: second) { _ in false }
        precondition(!failedCopy.copiedToClipboard && failedCopy.url == second)
        precondition((try? Data(contentsOf: second)) == png)
        print("Screenshot clipboard tests passed (isolated pasteboard, actual PNG bytes and dimensions, save before copy, failed save unchanged, copy failure preserves PNG).")
    }
}
