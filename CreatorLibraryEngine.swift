import Foundation
import CryptoKit
import Darwin

struct CreatorScan: Sendable {
    let name: String
    let root: URL
    let legacyRoot: URL?
    let items: [CreatorItem]
    let discovered: Int
    let unavailable: Int
    let limited: Bool
    let local: Bool
}
struct CreatorBatchState: Codable, Sendable {
    let state: String
    let pending: [String]
    let completed: Int
    let failed: Int
    let skipped: Int
    let updatedAt: Date
}
enum CreatorLibraryEngine {
    private static let fm = FileManager.default
    static func fail(_ message: String) -> NSError {
        NSError(domain: "HartBeatCreatorLibrary", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
    static func tool(_ name: String) throws -> String {
        guard let path = ["/opt/homebrew/bin/", "/usr/local/bin/"].map({ $0 + name }).first(where: { fm.isExecutableFile(atPath: $0) }) else {
            throw fail("Missing " + name + ". See Setup & Installation.")
        }
        return path
    }
    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    static func hashFile(_ url: URL) throws -> String {
        let f = try FileHandle(forReadingFrom: url); defer { try? f.close() }
        var hash = SHA256()
        while let data = try f.read(upToCount: 1024 * 1024), !data.isEmpty { hash.update(data: data) }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
    // JSON on stdout must never be mixed with stderr. No shell, cookies or user config.
    static func yt(_ args: [String], timeout: TimeInterval, session: ProcessingSession? = nil) throws -> Data {
        let binary = try tool("yt-dlp")
        let scratch = fm.temporaryDirectory.appendingPathComponent("hartbeat-batch-" + UUID().uuidString)
        try fm.createDirectory(at: scratch, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: scratch) }
        let stdout = scratch.appendingPathComponent("stdout"), stderr = scratch.appendingPathComponent("stderr")
        guard fm.createFile(atPath: stdout.path, contents: nil), fm.createFile(atPath: stderr.path, contents: nil) else { throw fail("Cannot prepare extraction logs.") }
        let out = try FileHandle(forWritingTo: stdout), err = try FileHandle(forWritingTo: stderr)
        defer { try? out.close(); try? err.close() }
        let p = Process(); p.executableURL = URL(fileURLWithPath: binary)
        let progressArguments = session == nil ? ["--no-progress"] : ProcessingSignals.downloadArguments
        p.arguments = ["--ignore-config", "--no-cache-dir", "--socket-timeout", "20", "--retries", "0", "--fragment-retries", "0", "--extractor-retries", "0", "--sleep-requests", "1", "--no-warnings"] + progressArguments + args
        p.standardOutput = out; p.standardError = err
        // Read progress incrementally from the existing private scratch logs.
        // Keep the original output limit, timeout and termination policy.
        let readOut = session == nil ? nil : try FileHandle(forReadingFrom: stdout)
        let readErr = session == nil ? nil : try FileHandle(forReadingFrom: stderr)
        defer { try? readOut?.close(); try? readErr?.close() }
        var outLines = ProgressLineBuffer(), errLines = ProgressLineBuffer()
        func poll() {
            guard let session else { return }
            if let readOut { outLines.append(readOut.readData(ofLength: 65536)) { ProcessingSignals.download($0, into: session) } }
            if let readErr { errLines.append(readErr.readData(ofLength: 65536)) { ProcessingSignals.download($0, into: session) } }
        }
        try p.run()
        let end = Date().addingTimeInterval(timeout)
        while p.isRunning && Date() < end { poll(); Thread.sleep(forTimeInterval: 0.2) }
        poll()
        if p.isRunning {
            p.terminate()
            let grace = Date().addingTimeInterval(3)
            while p.isRunning && Date() < grace { Thread.sleep(forTimeInterval: 0.1) }
            if p.isRunning { _ = Darwin.kill(p.processIdentifier, SIGKILL) }
            p.waitUntilExit()
            throw fail("Creator scan or download timed out. Please try again later.")
        }
        guard p.terminationStatus == 0 else { throw fail("The platform did not return accessible media. Confirm the URL and your permission to access it; no automatic retry.") }
        let size = (try stdout.resourceValues(forKeys: [.fileSizeKey])).fileSize ?? 0
        guard size <= 64 * 1024 * 1024 else { throw fail("Metadata exceeds the candidate limit.") }
        return try Data(contentsOf: stdout)
    }
    static func scanLocal(path: String, destination: String) throws -> CreatorScan {
        let dir = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .contentModificationDateKey]
        let extensions = Set(["mp4", "mov", "m4v", "mkv", "webm", "mp3", "m4a", "wav", "aac", "flac", "ogg", "aiff"])
        let files = try fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: Array(keys), options: [.skipsHiddenFiles])
            .compactMap { url -> (URL, Date?)? in
                guard extensions.contains(url.pathExtension.lowercased()),
                      let v = try? url.resourceValues(forKeys: keys), v.isRegularFile == true, v.isSymbolicLink != true else { return nil }
                return (url, v.contentModificationDate)
            }.sorted {
                if $0.1 != $1.1 { return ($0.1 ?? .distantPast) > ($1.1 ?? .distantPast) }
                return $0.0.path < $1.0.path
            }
        let date = ISO8601DateFormatter(); date.formatOptions = [.withFullDate]
        let probe = try tool("ffprobe")
        var items: [CreatorItem] = [], unavailable = 0
        for (i, file) in files.prefix(CreatorPolicy.cap).enumerated() {
            do {
                let id = try hashFile(file.0)
                let result = try? VideoModel.run(probe, ["-v", "error", "-show_entries", "format=duration", "-of", "default=noprint_wrappers=1:nokey=1", file.0.path])
                let duration = result.flatMap { Double($0.trimmingCharacters(in: .whitespacesAndNewlines)) }.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
                items.append(CreatorItem(id: id, title: file.0.deletingPathExtension().lastPathComponent, source: file.0.path, date: file.1.map { date.string(from: $0) }, duration: duration, position: i, local: true, timestamp: file.1?.timeIntervalSince1970))
            } catch { unavailable += 1 }
        }
        let locations = try CreatorLibraryStorage.libraryRoot(destination: destination, platform: "Local", identity: dir.path, name: dir.lastPathComponent)
        return CreatorScan(name: dir.lastPathComponent, root: locations.root, legacyRoot: locations.legacy, items: items, discovered: files.count, unavailable: unavailable, limited: files.count > CreatorPolicy.cap, local: true)
    }
    static func remoteOptions(_ platform: CreatorPlatform) throws -> [String] {
        if platform == .youtube {
            let deno = try tool("deno")
            return ["--js-runtimes", "deno:" + deno, "--remote-components", "ejs:npm"]
        }
        return []
    }
    static func scanRemote(platform: CreatorPlatform, url: String, destination: String) throws -> CreatorScan {
        guard (platform == .youtube || platform == .tiktok),
              let address = CreatorPolicy.remoteURL(url, platform: platform) else {
            throw fail("Enter a valid " + platform.rawValue + " creator URL or @handle.")
        }
        let data = try yt(try remoteOptions(platform) + ["--no-flat-playlist", "--ignore-errors", "--skip-download", "--dump-single-json", "--playlist-end", String(CreatorPolicy.cap + 1), "--", address.absoluteString], timeout: 1800)
        guard let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let entries = dict["entries"] as? [Any],
              let identity = dict["id"] as? String, !identity.isEmpty else { throw fail("No creator library was returned. Check the profile URL and availability.") }
        let channelFields = address.path == "/playlist" ? ["title"] : ["channel", "uploader", "title"]
        let title = channelFields.compactMap { dict[$0] as? String }
            .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? address.lastPathComponent
        let dateFormatter = ISO8601DateFormatter(); dateFormatter.formatOptions = [.withFullDate]
        var items: [CreatorItem] = [], unavailable = 0
        for (i, entry) in entries.prefix(CreatorPolicy.cap).enumerated() {
            guard let e = entry as? [String: Any], let id = e["id"] as? String,
                  e["is_live"] as? Bool != true,
                  !["is_live", "is_upcoming", "post_live"].contains(e["live_status"] as? String ?? ""),
                  !["private", "needs_auth", "subscriber_only", "premium_only"].contains(e["availability"] as? String ?? "") else { unavailable += 1; continue }
            let source: String
            switch platform {
            case .youtube:
                guard CreatorPolicy.validVideoID(id) else { unavailable += 1; continue }
                source = "https://www.youtube.com/watch?v=" + id
            case .tiktok:
                guard let video = CreatorPolicy.tiktokVideoURL(profile: address, id: id) else { unavailable += 1; continue }
                source = video
            default: unavailable += 1; continue
            }
            let metadata = SourceMetadata.extract(from: e)
            let description = metadata.description
            let name = [e["title"] as? String, description].compactMap { $0 }.first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? "Untitled video"
            let duration = (e["duration"] as? NSNumber)?.doubleValue
            let timestamp = (e["timestamp"] as? NSNumber)?.doubleValue
            let knownTime = timestamp.flatMap { $0.isFinite && $0 > 0 && $0 <= 4102444800 ? $0 : nil }
            let date = CreatorPolicy.date(e["upload_date"] as? String) ?? knownTime.map { dateFormatter.string(from: Date(timeIntervalSince1970: $0)) }
            items.append(CreatorItem(id: id, title: name, source: source, date: date, duration: duration.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }, position: i, local: false, timestamp: knownTime, description: description, hashtags: metadata.hashtags.isEmpty ? nil : metadata.hashtags))
        }
        guard !items.isEmpty else { throw fail("No accessible videos found for this creator. No media downloaded.") }
        let total = max(entries.count, dict["playlist_count"] as? Int ?? 0)
        let locations = try CreatorLibraryStorage.libraryRoot(destination: destination, platform: platform.rawValue, identity: identity, name: title)
        return CreatorScan(name: title, root: locations.root, legacyRoot: locations.legacy, items: items, discovered: total, unavailable: unavailable, limited: total > CreatorPolicy.cap, local: false)
    }
    static func receipt(_ item: CreatorItem, scan: CreatorScan, output: CreatorOutput) -> CreatorReceipt? {
        CreatorLibraryStorage.verifiedReceipt(item, root: scan.root, legacy: scan.legacyRoot, output: output)
    }
    static func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(value).write(to: url, options: .atomic)
    }
    static func runItem(_ item: CreatorItem, root: URL, output: CreatorOutput, session: ProcessingSession? = nil) throws -> URL {
        let ffmpeg = try tool("ffmpeg"), ffprobe = try tool("ffprobe")
        _ = try tool("whisper-cli")
        guard let model = VideoModel.localWhisperModel() else { throw fail("Select a compatible Whisper model before starting.") }
        let available = try root.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage ?? 0
        guard available >= (item.local ? 1_000_000_000 : 4_000_000_000) else {
            throw fail("Insufficient free storage for media and temporary transcription. Choose another destination.")
        }
        let target = try CreatorLibraryStorage.targetFolder(item, root: root, output: output)
        guard !fm.fileExists(atPath: target.path) else { throw fail("Existing item needs review; nothing overwritten.") }
        let stage = root.appendingPathComponent(".incoming-" + UUID().uuidString, isDirectory: true)
        try CreatorLibraryStorage.directory(stage)
        let audio = stage.appendingPathComponent("audio.mp3")
        let video = stage.appendingPathComponent("video.mp4")
        let input: String
        if item.local {
            let source = URL(fileURLWithPath: item.source)
            let values = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            guard output == .transcript, values.isRegularFile == true, values.isSymbolicLink != true, try hashFile(source) == item.id else { throw fail("Local file changed since scanning, or unsupported output.") }
            input = source.path
        } else {
            guard let platform = CreatorPolicy.checkedRemoteItem(item) else { throw fail("Invalid video URL or identity.") }
            let common = try remoteOptions(platform) + ["--no-playlist", "--max-filesize", "1G", "--ffmpeg-location", ffmpeg]
            session?.begin("Downloading batch media · current stream")
            if output == .video {
                _ = try yt(common + ["-f", "bv*[ext=mp4]+ba[ext=m4a]/b[ext=mp4]", "--merge-output-format", "mp4", "-o", stage.appendingPathComponent("video.%(ext)s").path, "--", item.source], timeout: 3600, session: session)
                try VideoModel.requireStream(file: video.path, type: "video", ffprobe: ffprobe)
                try VideoModel.validatePlayable(video.path, ffmpeg: ffmpeg, session: session)
                try ProcessingCommand.ffmpeg(ffmpeg, ["-nostdin", "-i", video.path, "-vn", "-c:a", "libmp3lame", audio.path], stage: "Extracting batch audio", session: session)
            } else {
                _ = try yt(common + ["-f", "bestaudio/best", "-x", "--audio-format", "mp3", "-o", stage.appendingPathComponent("audio.%(ext)s").path, "--", item.source], timeout: 3600, session: session)
            }
            input = audio.path
        }
        try VideoModel.requireStream(file: input, type: "audio", ffprobe: ffprobe)
        if !item.local { try VideoModel.validatePlayable(input, ffmpeg: ffmpeg, session: session) }
        let body = try VideoModel.localTranscription(audioPath: input, outputFolder: stage.path, ffmpeg: ffmpeg, session: session)
        session?.begin("Saving batch transcript and verifying original")
        if item.local, try hashFile(URL(fileURLWithPath: item.source)) != item.id { throw fail("Original changed while transcribing.") }
        let dateLabel = item.local ? "Local file modification date" : "Reported upload date"
        let md = "# " + CreatorPolicy.safeText(item.title) + "\n\nSource: " + CreatorPolicy.safeText(item.source) + "\n\n" + dateLabel + ": " + (item.date ?? "Unknown") + "\n\nMachine-generated with local whisper.cpp (" + URL(fileURLWithPath: model).lastPathComponent + "); not independently verified.\n\n## Transcript\n\n" + body + "\n"
        let bytes = Data(md.utf8)
        try bytes.write(to: stage.appendingPathComponent("transcript.md"), options: .atomic)
        if !item.local {
            try Data(item.source.utf8).write(to: stage.appendingPathComponent("source-url.txt"))
            try SourceMetadata(description: item.description, hashtags: item.hashtags ?? []).writeSidecars(to: stage)
        }
        let record = CreatorReceipt(item: item, output: output, completedAt: Date(), model: URL(fileURLWithPath: model).lastPathComponent, transcriptSHA256: digest(bytes))
        try writeJSON(record, to: stage.appendingPathComponent("metadata.json"))
        // Only remove our temporary audio after recording a valid nonempty transcript.
        if !item.local && output == .transcript { try fm.removeItem(at: audio) }
        try fm.moveItem(at: stage, to: target)
        return target
    }
    static func updateIndex(_ scan: CreatorScan) throws {
        let records = CreatorLibraryStorage.records(root: scan.root, legacy: scan.legacyRoot)
        try writeJSON(records.map { $0.receipt }, to: scan.root.appendingPathComponent("creator-index.json"))
        var md = "# " + CreatorPolicy.safeText(scan.name) + "\n\nMachine-generated transcripts; verify against authorized sources. Newest known dates first.\n\n"
        for record in records {
            let saved = record.receipt
            let link = CreatorLibraryStorage.transcriptLink(folder: record.folder, root: scan.root)
            md += "- " + (saved.item.date ?? "Unknown date") + " — " + CreatorPolicy.safeText(saved.item.title) + " (" + saved.output.rawValue + "): [transcript](" + link + ")\n"
        }
        try Data(md.utf8).write(to: scan.root.appendingPathComponent("knowledge-library.md"), options: .atomic)
    }
}
