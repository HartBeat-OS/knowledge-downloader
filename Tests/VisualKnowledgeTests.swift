import Foundation
import AVFoundation
import CoreVideo

@main
enum VisualKnowledgeTests {
    static func options(_ mode: VisualMode, interval: Int = 4, zip: Bool = true) -> VisualOptions {
        VisualOptions(mode: mode, sensitivity: .balanced, interval: interval, format: .jpeg,
                      recognizeText: false, timestampTranscript: false, zip: zip)
    }
    static func makeVideo(_ file: URL) async throws {
        let writer = try AVAssetWriter(outputURL: file, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 320, AVVideoHeightKey: 180
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 320, kCVPixelBufferHeightKey as String: 180
        ])
        guard writer.canAdd(input) else { throw VisualKnowledgeEngine.fail("Cannot add fixture video input.") }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? VisualKnowledgeEngine.fail("Fixture writer failed.") }
        writer.startSession(atSourceTime: .zero)
        for n in 0..<24 {
            while !input.isReadyForMoreMediaData {
                guard writer.status == .writing else { throw writer.error ?? VisualKnowledgeEngine.fail("Fixture writer stopped.") }
                try await Task.sleep(nanoseconds: 5_000_000)
            }
            var buffer: CVPixelBuffer?
            guard CVPixelBufferCreate(kCFAllocatorDefault, 320, 180, kCVPixelFormatType_32BGRA, nil, &buffer) == kCVReturnSuccess,
                  let buffer else { throw VisualKnowledgeEngine.fail("Cannot make fixture pixels.") }
            CVPixelBufferLockBaseAddress(buffer, [])
            if let base = CVPixelBufferGetBaseAddress(buffer) {
                memset(base, n < 8 ? 0 : 255, CVPixelBufferGetBytesPerRow(buffer) * 180)
                // Opaque black/white frames.
                let bytes = base.assumingMemoryBound(to: UInt8.self)
                for row in 0..<180 { for col in 0..<320 { bytes[row * CVPixelBufferGetBytesPerRow(buffer) + col * 4 + 3] = 255 } }
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(n), timescale: 4)) else {
                throw writer.error ?? VisualKnowledgeEngine.fail("Fixture append failed.")
            }
        }
        writer.endSession(atSourceTime: CMTime(seconds: 6, preferredTimescale: 600))
        input.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? VisualKnowledgeEngine.fail("Fixture finalize failed.") }
    }
    static func main() async throws {
        let black = VisualFingerprint(pixels: Array(repeating: 0, count: 64), words: ["intro"])
        let white = VisualFingerprint(pixels: Array(repeating: 255, count: 64), words: ["results"])
        var smart = VisualSelector(options: options(.smart))
        precondition(smart.evaluate(time: 0, fingerprint: black)?.reason == "initial")
        precondition(smart.evaluate(time: 1, fingerprint: black) == nil)
        precondition(smart.evaluate(time: 2, fingerprint: white) == nil)
        precondition(smart.evaluate(time: 3, fingerprint: white)?.reason == "visual change")
        precondition(smart.evaluate(time: 4, fingerprint: white) == nil)
        var hybrid = VisualSelector(options: options(.hybrid))
        let decisions = (0...5).compactMap { t in hybrid.evaluate(time: Double(t), fingerprint: t < 2 ? black : white)?.reason }
        precondition(decisions == ["initial", "visual change", "interval"])
        precondition(VisualPolicy.times(duration: 6, options: options(.fixed, interval: 2)) == [0, 2, 4])
        precondition(VisualPolicy.times(duration: 0, options: options(.smart)).isEmpty)
        precondition(!VisualPolicy.valid(duration: 4000, options: options(.fixed, interval: 1)))
        precondition(VisualPolicy.filename(index: 1, time: 10.5, format: .jpeg) == "0001_00-00-10-500.jpg")

        let root = FileManager.default.temporaryDirectory.appendingPathComponent("ivke-test-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root) }
        let src = root.appendingPathComponent("test.mp4")
        try await makeVideo(src)
        let original = try Data(contentsOf: src)
        let dest = root.appendingPathComponent("library")
        for (mode, interval, expected) in [(VisualMode.smart, 4, 2), (.fixed, 2, 3), (.hybrid, 4, 3)] {
            let output = try await VisualKnowledgeEngine.extract(video: src, destination: dest.path, options: options(mode, interval: interval), whisperModel: nil) { _, _ in }
            let index = try JSONDecoder().decode(VisualManifest.self, from: Data(contentsOf: output.appendingPathComponent("snapshot-index.json")))
            precondition(index.snapshots.count == expected, "Unexpected \(mode) snapshot count: \(index.snapshots.count)")
            precondition(index.snapshots.map(\.seconds) == index.snapshots.map(\.seconds).sorted())
            precondition(index.transcriptStatus.contains("No source transcript"))
            precondition(FileManager.default.fileExists(atPath: output.appendingPathComponent("AI-Knowledge-Package.zip").path))
            precondition(!FileManager.default.fileExists(atPath: output.appendingPathComponent("video.mp4").path))
            let unpacked = root.appendingPathComponent("unpacked-" + UUID().uuidString)
            try FileManager.default.createDirectory(at: unpacked, withIntermediateDirectories: false)
            try VisualKnowledgeEngine.run("/usr/bin/unzip", ["-q", output.appendingPathComponent("AI-Knowledge-Package.zip").path, "-d", unpacked.path])
            precondition(FileManager.default.fileExists(atPath: unpacked.appendingPathComponent("snapshot-index.json").path))
            for frame in index.snapshots { precondition(FileManager.default.fileExists(atPath: unpacked.appendingPathComponent(frame.file).path)) }
            precondition(!FileManager.default.fileExists(atPath: unpacked.appendingPathComponent("AI-Knowledge-Package.zip").path))
            for frame in index.snapshots { precondition(FileManager.default.fileExists(atPath: output.appendingPathComponent(frame.file).path)) }
        }
        let after = try Data(contentsOf: src)
        precondition(original == after)
        print("Visual Knowledge tests passed (smart/fixed/hybrid, real synthetic video, chronological images, verified ZIP, input preservation, bounds).")
    }
}
