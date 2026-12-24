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
        let suite = "com.hartbeatos.visual-tests." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { fatalError("Cannot create fixture preferences") }
        defer { defaults.removePersistentDomain(forName: suite) }
        precondition(VisualCompletionPolicy.openDestinationEnabled(in: defaults))
        defaults.set(false, forKey: VisualCompletionPolicy.openDestinationKey)
        precondition(!VisualCompletionPolicy.openDestinationEnabled(in: defaults))
        defaults.set(true, forKey: VisualCompletionPolicy.openDestinationKey)
        precondition(VisualCompletionPolicy.openDestinationEnabled(in: defaults))
        let media = URL(fileURLWithPath: "/test/library/clip", isDirectory: true)
        let package = media.appendingPathComponent("AI Knowledge Package", isDirectory: true)
        let second = URL(fileURLWithPath: "/test/library/other/package", isDirectory: true)
        precondition(VisualCompletionPolicy.singleAction(outputs: [package], automatic: true, cancelled: false, enabled: true) == .open(media))
        precondition(VisualCompletionPolicy.singleAction(outputs: [package], automatic: false, cancelled: false, enabled: true) == .open(package))
        precondition(VisualCompletionPolicy.singleAction(outputs: [package, second], automatic: false, cancelled: false, enabled: true) == .reveal([package, second]))
        precondition(VisualCompletionPolicy.singleAction(outputs: [], automatic: true, cancelled: false, enabled: true) == nil)
        precondition(VisualCompletionPolicy.singleAction(outputs: [package], automatic: true, cancelled: false, enabled: false) == nil)
        precondition(VisualCompletionPolicy.singleAction(outputs: [package], automatic: true, cancelled: true, enabled: true) == nil)
        precondition(VisualCompletionPolicy.batchFolder(root: media, finished: true, packagesSaved: 2, enabled: true) == media)
        precondition(VisualCompletionPolicy.batchFolder(root: media, finished: false, packagesSaved: 2, enabled: true) == nil)
        precondition(VisualCompletionPolicy.batchFolder(root: media, finished: true, packagesSaved: 0, enabled: true) == nil)
        precondition(VisualCompletionPolicy.batchFolder(root: media, finished: true, packagesSaved: 2, enabled: false) == nil)
        let initial = VisualOptions.saved(in: defaults)
        precondition(initial.mode == .smart && initial.sensitivity == .balanced && initial.interval == 10 && initial.format == .jpeg)
        precondition(initial.recognizeText && initial.timestampTranscript && initial.zip)
        defaults.set(VisualMode.hybrid.rawValue, forKey: "ivkeMode")
        defaults.set(VisualImageFormat.png.rawValue, forKey: "ivkeFormat")
        defaults.set(999, forKey: "ivkeInterval")
        defaults.set(false, forKey: "ivkeZip")
        let custom = VisualOptions.saved(in: defaults)
        precondition(custom.mode == .hybrid && custom.format == .png && custom.interval == 600 && !custom.zip)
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
        let missing = root.appendingPathComponent("missing.mp4")
        let partial = await VisualKnowledgeEngine.processFiles([src, missing], destination: dest.path,
            options: options(.fixed, interval: 4, zip: false), whisperModel: nil) { _, _ in }
        precondition(partial.outputs.count == 1 && !partial.cancelled && partial.summary.contains("1 failed"))
        let failed = await VisualKnowledgeEngine.processFiles([missing], destination: dest.path,
            options: options(.fixed, interval: 4, zip: false), whisperModel: nil) { _, _ in }
        precondition(failed.outputs.isEmpty && !failed.cancelled && failed.summary.contains("1 failed"))
        for (mode, interval, expected) in [(VisualMode.smart, 4, 2), (.fixed, 2, 3), (.hybrid, 4, 3)] {
            let output = try await VisualKnowledgeEngine.extract(video: src, destination: dest.path, options: options(mode, interval: interval), whisperModel: nil) { _, _ in }
            let index = try JSONDecoder().decode(VisualManifest.self, from: Data(contentsOf: output.appendingPathComponent("snapshot-index.json")))
            precondition(index.snapshots.count == expected, "Unexpected \(mode) snapshot count: \(index.snapshots.count)")
            precondition(index.snapshots.map(\.seconds) == index.snapshots.map(\.seconds).sorted())
            precondition(index.transcriptStatus.contains("No source transcript"))
            precondition(FileManager.default.fileExists(atPath: output.appendingPathComponent("AI-Knowledge-Feed-Package.zip").path))
            precondition(!FileManager.default.fileExists(atPath: output.appendingPathComponent("video.mp4").path))
            let unpacked = root.appendingPathComponent("unpacked-" + UUID().uuidString)
            try FileManager.default.createDirectory(at: unpacked, withIntermediateDirectories: false)
            try VisualKnowledgeEngine.run("/usr/bin/unzip", ["-q", output.appendingPathComponent("AI-Knowledge-Feed-Package.zip").path, "-d", unpacked.path])
            precondition(!FileManager.default.fileExists(atPath: unpacked.appendingPathComponent("snapshot-index.json").path))
            precondition(FileManager.default.fileExists(atPath: unpacked.appendingPathComponent("knowledge-package.md").path))
            for frame in index.snapshots { precondition(FileManager.default.fileExists(atPath: unpacked.appendingPathComponent(frame.file).path)) }
            precondition(!FileManager.default.fileExists(atPath: unpacked.appendingPathComponent("AI-Knowledge-Feed-Package.zip").path))
            for frame in index.snapshots { precondition(FileManager.default.fileExists(atPath: output.appendingPathComponent(frame.file).path)) }
        }
        // Exercise the complete export contract with legacy/local sidecars and PNG selection.
        let item = dest.appendingPathComponent("TikTok/Test Creator/Example", isDirectory: true)
        try FileManager.default.createDirectory(at: item, withIntermediateDirectories: true)
        let managed = item.appendingPathComponent("video.mp4")
        try FileManager.default.copyItem(at: src, to: managed)
        let fixture: [String: String] = [
            "transcript.md": "# Example transcript\n\nAuthentic fixture text.",
            "hashtags.txt": "#Example\n",
            "source-url.txt": "https://example.com/media\n",
            "description.txt": "Slide description from the source.",
            "metadata.json": "{\"internal\":true}",
            "captions.srt": "1\n00:00:00,000 --> 00:00:02,000\nAuthentic fixture cue.\n",
            "audio.mp3": "Fixture: not media to export.",
            "unrelated.txt": "Do not export."
        ]
        for (name, content) in fixture {
            try Data(content.utf8).write(to: item.appendingPathComponent(name))
        }
        // A previous package must stay byte-for-byte intact when a new export is produced.
        let legacyFolder = item.appendingPathComponent("AI Knowledge Package", isDirectory: true)
        try FileManager.default.createDirectory(at: legacyFolder, withIntermediateDirectories: false)
        let legacyArchive = legacyFolder.appendingPathComponent("AI-Knowledge-Package.zip")
        try VisualKnowledgeEngine.run("/usr/bin/zip", ["-j", "-q", legacyArchive.path, item.appendingPathComponent("transcript.md").path])
        let legacyBytes = try Data(contentsOf: legacyArchive)
        let pngOptions = VisualOptions(mode: .fixed, sensitivity: .balanced, interval: 2, format: .png,
                                       recognizeText: false, timestampTranscript: false, zip: true)
        let output = try await VisualKnowledgeEngine.extract(video: managed, destination: dest.path, options: pngOptions, whisperModel: nil) { _, _ in }
        precondition(output.standardizedFileURL.path != legacyFolder.standardizedFileURL.path)
        let retainedLegacyBytes = try Data(contentsOf: legacyArchive)
        precondition(retainedLegacyBytes == legacyBytes)
        precondition(!FileManager.default.fileExists(atPath: output.appendingPathComponent("AI-Knowledge-Package.zip").path))
        let manifest = try JSONDecoder().decode(VisualManifest.self, from: Data(contentsOf: output.appendingPathComponent("snapshot-index.json")))
        precondition(manifest.snapshots.count == 3)
        let exported = root.appendingPathComponent("knowledge-only")
        try FileManager.default.createDirectory(at: exported, withIntermediateDirectories: false)
        try VisualKnowledgeEngine.run("/usr/bin/unzip", ["-q", output.appendingPathComponent("AI-Knowledge-Feed-Package.zip").path, "-d", exported.path])
        let expectedTop = Set(["transcript.md", "transcript-timestamped.md", "description.md", "hashtags.txt", "source-url.txt", "knowledge-package.md", "Snapshots"])
        let top = try FileManager.default.contentsOfDirectory(atPath: exported.path)
        precondition(Set(top) == expectedTop)
        for name in ["transcript.md", "hashtags.txt", "source-url.txt"] {
            let bytes = try Data(contentsOf: exported.appendingPathComponent(name))
            precondition(bytes == Data(fixture[name]!.utf8))
        }
        let markdown = try String(contentsOf: exported.appendingPathComponent("transcript-timestamped.md"), encoding: .utf8)
        precondition(markdown.contains("00:00:00,000 --> 00:00:02,000") && markdown.contains("Authentic fixture cue."))
        let description = try String(contentsOf: exported.appendingPathComponent("description.md"), encoding: .utf8)
        precondition(description.contains(fixture["description.txt"]!))
        let guide = try String(contentsOf: exported.appendingPathComponent("knowledge-package.md"), encoding: .utf8)
        let expectedImages = manifest.snapshots.enumerated().map { VisualPolicy.filename(index: $0.offset + 1, time: $0.element.seconds, format: .jpeg) }
        let images = try FileManager.default.contentsOfDirectory(atPath: exported.appendingPathComponent("Snapshots").path)
        precondition(Set(images) == Set(expectedImages))
        for (i, frame) in manifest.snapshots.enumerated() {
            let local = output.appendingPathComponent(frame.file)
            precondition(local.pathExtension == "png" && FileManager.default.fileExists(atPath: local.path))
            let jpeg = try Data(contentsOf: exported.appendingPathComponent("Snapshots").appendingPathComponent(expectedImages[i]))
            precondition(Array(jpeg.prefix(2)) == [0xff, 0xd8])
            precondition(guide.contains("Snapshots/" + expectedImages[i]))
        }
        for name in ["metadata.json", "captions.srt", "description.txt", "snapshot-index.json"] {
            precondition(FileManager.default.fileExists(atPath: output.appendingPathComponent(name).path))
        }
        // Automatic extraction must not invoke Whisper again for an existing plain transcript.
        let autoItem = dest.appendingPathComponent("AutomaticReuse")
        try FileManager.default.createDirectory(at: autoItem, withIntermediateDirectories: false)
        let autoVideo = autoItem.appendingPathComponent("video.mp4")
        try FileManager.default.copyItem(at: src, to: autoVideo)
        try Data("Existing plain transcript".utf8).write(to: autoItem.appendingPathComponent("transcript.md"))
        let autoOptions = VisualOptions(mode: .fixed, sensitivity: .balanced, interval: 2, format: .jpeg,
            recognizeText: false, timestampTranscript: true, zip: true)
        let auto = try await VisualKnowledgeEngine.extract(video: autoVideo, destination: dest.path,
            options: autoOptions, whisperModel: nil, reuseExistingTranscript: true) { _, _ in }
        let autoManifest = try JSONDecoder().decode(VisualManifest.self, from: Data(contentsOf: auto.appendingPathComponent("snapshot-index.json")))
        precondition(autoManifest.transcriptStatus.contains("no repeat transcription"))
        precondition(FileManager.default.fileExists(atPath: auto.appendingPathComponent("AI-Knowledge-Feed-Package.zip").path))
        let autoBytes = try Data(contentsOf: auto.appendingPathComponent("transcript.md"))
        precondition(autoBytes == Data("Existing plain transcript".utf8))
        precondition(FileManager.default.fileExists(atPath: autoVideo.path))
        let managedAfter = try Data(contentsOf: managed)
        precondition(managedAfter == original)
        for (name, content) in fixture {
            let retained = try Data(contentsOf: item.appendingPathComponent(name))
            precondition(retained == Data(content.utf8))
        }
        let after = try Data(contentsOf: src)
        precondition(original == after)
        print("Visual Knowledge tests passed (smart/fixed/hybrid, real synthetic video, chronological images, knowledge-only ZIP allowlist, PNG-to-JPEG export, Markdown cues and descriptions, input preservation, bounds).")
    }
}
