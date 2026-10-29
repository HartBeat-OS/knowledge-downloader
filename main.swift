import SwiftUI
import AppKit

// HartBeat OS Video Downloader v1.7.4
// Version visible in application window for reproducible testing.
private let hartBeatVideoVersion = "1.7.4"

@MainActor
final class VideoModel: ObservableObject {
    @Published var platform = "Instagram"
    @Published var url = ""
    @Published var folder: String
    @Published var busy = false
    @Published var status = "Ready to download"

    init() {
        folder = UserDefaults.standard.string(
            forKey: "videoDestination"
        ) ?? NSHomeDirectory() +
            "/Downloads/HartBeatOS-Research-Videos"

        if let clip = NSPasteboard.general.string(forType: .string),
           clip.hasPrefix("https://") {
            url = clip.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Use This Folder"
        panel.directoryURL = URL(fileURLWithPath: folder)

        if panel.runModal() == .OK, let selected = panel.url {
            folder = selected.path
            UserDefaults.standard.set(folder, forKey: "videoDestination")
        }
    }

    func pasteOrClearURL() {
        if !url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            url = ""
            status = "Ready to download"
        } else if let value = NSPasteboard.general.string(forType: .string) {
            url = value.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    // Only trust supported HTTPS hostnames, not URL text or lookalike domains.
    nonisolated static func detectedPlatform(for host: String) -> String? {
        let domains: [(String, [String])] = [
            ("YouTube", ["youtube.com", "youtu.be"]),
            ("Instagram", ["instagram.com"]),
            ("TikTok", ["tiktok.com"])
        ]
        for (name, hosts) in domains {
            if hosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
                return name
            }
        }
        return nil
    }

    func download() {
        let link = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = URL(string: link),
              parsed.scheme == "https",
              let host = parsed.host?.lowercased() else {
            status = "Please enter a complete HTTPS video URL."
            return
        }

        guard let source = Self.detectedPlatform(for: host) else {
            status = "Unsupported video URL. Use a YouTube, Instagram, or TikTok HTTPS link."
            return
        }

        // Update the visible radio selection before starting the download.
        platform = source
        let destination = folder
        busy = true
        status = "Downloading video and checking captions..."

        Task.detached {
            do {
                let savedFolder = try Self.performDownload(
                    link: link,
                    platform: source,
                    destination: destination
                )

                await MainActor.run {
                    self.status = "Download processed. See transcript-status.txt for transcript result. Opening Finder."
                    self.busy = false
                    NSWorkspace.shared.open(
                        URL(fileURLWithPath: savedFolder)
                    )
                }
            } catch {
                await MainActor.run {
                    self.status = "Download failed: " + error.localizedDescription
                    self.busy = false
                }
            }
        }
    }

    nonisolated static func run(
        _ executable: String,
        _ arguments: [String]
    ) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let output = String(decoding: data, as: UTF8.self)

        guard process.terminationStatus == 0 else {
            throw NSError(
                domain: "HartBeatDownloader",
                code: Int(process.terminationStatus),
                userInfo: [
                    NSLocalizedDescriptionKey:
                        String(output.suffix(900))
                ]
            )
        }
        return output
    }

    // Conservative rolling-caption cleanup: removes repeated cue text and
    // repeated word overlap, without guessing words or changing original SRTs.
    nonisolated static func makeMarkdownTranscript(
        rawSRT: String, title: String, sourceURL: String, captionName: String
    ) -> String {
        let normalized = rawSRT.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let blocks = normalized.components(separatedBy: "\n\n")
        var assembled: [String] = []
        for block in blocks {
            let lines = block.components(separatedBy: "\n")
            guard let timestampIndex = lines.firstIndex(where: { $0.contains(" --> ") }) else {
                continue
            }
            let caption = lines.dropFirst(timestampIndex + 1)
                .map { line in
                    // SRT may contain basic styling tags; preserve spoken text.
                    line.replacingOccurrences(of: "<[^>]+>", with: "",
                                              options: .regularExpression)
                }
                .joined(separator: " ")
                .split(whereSeparator: { $0.isWhitespace })
                .joined(separator: " ")
            guard !caption.isEmpty else { continue }
            let incoming = caption.split(separator: " ").map(String.init)
            if assembled.isEmpty {
                assembled.append(contentsOf: incoming)
                continue
            }
            // Rolling captions often repeat entire previous lines. Compare
            // the existing suffix with the next caption prefix.
            let maxOverlap = min(assembled.count, incoming.count)
            var overlap = 0
            if maxOverlap > 0 {
                for length in stride(from: maxOverlap, through: 1, by: -1) {
                    let previous = assembled.suffix(length).map { $0.lowercased() }
                    let next = incoming.prefix(length).map { $0.lowercased() }
                    if previous.elementsEqual(next) {
                        overlap = length
                        break
                    }
                }
            }
            assembled.append(contentsOf: incoming.dropFirst(overlap))
        }
        // Markdown is an explicitly derived transcript, not source evidence.
        // Use one flowing paragraph; punctuation comes from source captions.
        let body = assembled.joined(separator: " ")
        let safeTitle = title.replacingOccurrences(of: "\n", with: " ")
        return "# " + safeTitle + "\n\n" +
            "Source URL: " + sourceURL + "\n\n" +
            "Caption source: `" + captionName + "`\n\n" +
            "Processing: Derived from source SRT; rolling overlaps removed conservatively. " +
            "Not independently verified against audio. Original SRT retained.\n\n" +
            "## Transcript\n\n" + body + "\n"
    }

    // Output stays short and stable inside a title-based video folder.
    // A local whisper.cpp installation is optional. It must have a model file.
    nonisolated static func localWhisperModel() -> String? {
        let fm = FileManager.default
        let home = NSHomeDirectory()
        let configured = ProcessInfo.processInfo.environment["HARTBEAT_WHISPER_MODEL"]
        let candidates = [configured,
                          home + "/.local/share/whisper.cpp/models/ggml-base.en.bin",
                          home + "/whisper.cpp/models/ggml-base.en.bin",
                          "/opt/homebrew/share/whisper-cpp/models/ggml-base.en.bin"]
        return candidates.compactMap { $0 }.first { fm.fileExists(atPath: $0) }
    }

    nonisolated static func localTranscription(
        audioPath: String, outputFolder: String, ffmpeg: String
    ) throws -> String {
        let fm = FileManager.default
        let bins = ["/opt/homebrew/bin/whisper-cli", "/usr/local/bin/whisper-cli"]
        guard let binary = bins.first(where: { fm.isExecutableFile(atPath: $0) }) else {
            throw NSError(domain: "HartBeatDownloader", code: 10, userInfo: [
                NSLocalizedDescriptionKey: "Local transcription unavailable: install whisper-cpp (brew install whisper-cpp)."
            ])
        }
        guard let model = localWhisperModel() else {
            throw NSError(domain: "HartBeatDownloader", code: 11, userInfo: [
                NSLocalizedDescriptionKey: "Whisper model missing. Set HARTBEAT_WHISPER_MODEL to an installed ggml model path."
            ])
        }
        // whisper.cpp expects 16 kHz, mono WAV; keep the user's original MP3.
        let wav = outputFolder + "/.transcribe.wav"
        let prefix = outputFolder + "/.local-transcript"
        defer {
            try? fm.removeItem(atPath: wav)
            try? fm.removeItem(atPath: prefix + ".txt")
        }
        _ = try run(ffmpeg, ["-nostdin", "-y", "-i", audioPath,
                             "-ar", "16000", "-ac", "1", "-c:a", "pcm_s16le", wav])
        _ = try run(binary, ["-m", model, "-f", wav, "-otxt", "-of", prefix])
        let text = try String(contentsOfFile: prefix + ".txt", encoding: .utf8)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            throw NSError(domain: "HartBeatDownloader", code: 12, userInfo: [
                NSLocalizedDescriptionKey: "Whisper returned an empty transcript."
            ])
        }
        return text
    }

    // ffprobe verifies that a real decodable stream exists. An MP4 extension
    // alone does not make a video playable in macOS QuickTime.
    nonisolated static func requireStream(
        file: String, type: String, ffprobe: String
    ) throws {
        let result = try run(ffprobe, [
            "-v", "error", "-select_streams", type == "audio" ? "a:0" : "v:0",
            "-show_entries", "stream=codec_name", "-of", "default=noprint_wrappers=1:nokey=1",
            file
        ]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !result.isEmpty else {
            throw NSError(domain: "HartBeatDownloader", code: 20, userInfo: [
                NSLocalizedDescriptionKey: "Downloaded media has no " + type +
                    " stream. The platform may have supplied a silent or incomplete file."
            ])
        }
    }

    // Decode the entire media to catch damaged or invalid streams (not just headers).
    nonisolated static func validatePlayable(_ path: String, ffmpeg: String) throws {
        _ = try run(ffmpeg, ["-nostdin", "-v", "error", "-xerror",
                             "-i", path, "-f", "null", "-"])
    }

    nonisolated static func performDownload(
        link: String,
        platform: String,
        destination: String
    ) throws -> String {
        let fm = FileManager.default
        let tools = ["/opt/homebrew/bin", "/usr/local/bin"]
        guard let toolDir = tools.first(where: { fm.isExecutableFile(atPath: $0 + "/yt-dlp") }) else {
            throw NSError(domain: "HartBeatDownloader", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "yt-dlp missing. Run: brew install yt-dlp ffmpeg"
            ])
        }
        let videoTool = toolDir + "/yt-dlp"
        guard let ffmpegDir = tools.first(where: { fm.isExecutableFile(atPath: $0 + "/ffmpeg") }) else {
            throw NSError(domain: "HartBeatDownloader", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "ffmpeg missing. Run: brew install ffmpeg"
            ])
        }
        let ffmpeg = ffmpegDir + "/ffmpeg"
        let ffprobe = ffmpegDir + "/ffprobe"
        guard fm.isExecutableFile(atPath: ffprobe) else {
            throw NSError(domain: "HartBeatDownloader", code: 21, userInfo: [
                NSLocalizedDescriptionKey: "ffprobe is missing. Run: brew install ffmpeg"
            ])
        }
        let target = destination + "/" + platform
        try fm.createDirectory(atPath: target, withIntermediateDirectories: true)
        let staging = target + "/.hb-incoming-" + UUID().uuidString
        try fm.createDirectory(atPath: staging, withIntermediateDirectories: true)
        defer { try? fm.removeItem(atPath: staging) }

        let youtubeOptions: [String] = platform == "YouTube" ? [
            "--js-runtimes", "deno:/opt/homebrew/bin/deno", "--remote-components", "ejs:npm"
        ] : []
        if platform == "YouTube" && !fm.isExecutableFile(atPath: "/opt/homebrew/bin/deno") {
            throw NSError(domain: "HartBeatDownloader", code: 4, userInfo: [
                NSLocalizedDescriptionKey: "Deno not found. Run: brew install deno"
            ])
        }
        let template = "%(title).140B [%(id)s].%(ext)s"
        let output = try run(videoTool, youtubeOptions + [
            "--no-playlist", "--no-progress", "--ffmpeg-location", ffmpegDir,
            "--no-write-subs", "--no-write-auto-subs",
            // Prefer media already containing sound, then merge video+audio.
            "-f", "b[ext=mp4][acodec!=none]/bv*[ext=mp4]+ba[ext=m4a]/b[acodec!=none]/bv*+ba",
            "--merge-output-format", "mp4",
            "--print", "after_move:filepath", "-P", staging, "-o", template, link
        ])
        let candidates = output.components(separatedBy: .newlines).filter { $0.hasPrefix("/") }
        guard let videoPath = candidates.last(where: { fm.fileExists(atPath: $0) }) else {
            throw NSError(domain: "HartBeatDownloader", code: 3, userInfo: [
                NSLocalizedDescriptionKey: "Could not confirm downloaded video. " + String(output.suffix(400))
            ])
        }
        let originalURL = URL(fileURLWithPath: videoPath)
        let originalName = originalURL.deletingPathExtension().lastPathComponent
        let titlePattern = #" \[[^\[\]/]+\]$"#
        let cleanTitle = originalName.replacingOccurrences(
            of: titlePattern, with: "", options: .regularExpression
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        let folderTitle = String((cleanTitle.isEmpty ? "Untitled Video" : cleanTitle).prefix(85))
        let videoID = originalName.components(separatedBy: " [").last?
            .replacingOccurrences(of: "]", with: "") ?? "unknown"
        // ID in folder prevents two same-title videos from mixing. Filenames stay short.
        let safeID = String(videoID.replacingOccurrences(
            of: "[^A-Za-z0-9_-]", with: "", options: .regularExpression
        ).prefix(50))
        let videoFolder = target + "/" + folderTitle + " - " + (safeID.isEmpty ? "unknown" : safeID)
        try fm.createDirectory(atPath: videoFolder, withIntermediateDirectories: true)
        // Instagram/TikTok may return HEVC, AV1, VP9, or codec/container
        // combinations that QuickTime cannot play. Convert to H.264 + AAC.
        // Do not silently accept a video-only stream as a complete download.
        try requireStream(file: videoPath, type: "video", ffprobe: ffprobe)
        try requireStream(file: videoPath, type: "audio", ffprobe: ffprobe)
        let needsNormalization = platform != "YouTube" || originalURL.pathExtension.lowercased() != "mp4"
        let normalized = staging + "/.validated-video.mp4"
        if needsNormalization {
            _ = try run(ffmpeg, [
                "-nostdin", "-y", "-v", "error", "-xerror", "-i", videoPath,
                "-map", "0:v:0", "-map", "0:a:0",
                "-c:v", "libx264", "-preset", "medium", "-crf", "20",
                "-pix_fmt", "yuv420p", "-tag:v", "avc1",
                "-c:a", "aac", "-b:a", "192k", "-ar", "44100",
                "-movflags", "+faststart", normalized
            ])
        }
        let preparedVideo = needsNormalization ? normalized : videoPath
        try requireStream(file: preparedVideo, type: "video", ffprobe: ffprobe)
        try requireStream(file: preparedVideo, type: "audio", ffprobe: ffprobe)
        try validatePlayable(preparedVideo, ffmpeg: ffmpeg)

        // Derive MP3 from the validated file, avoiding malformed or empty audio.
        let preparedAudio = staging + "/.validated-audio.mp3"
        _ = try run(ffmpeg, [
            "-nostdin", "-y", "-v", "error", "-xerror", "-i", preparedVideo,
            "-map", "0:a:0", "-vn", "-c:a", "libmp3lame",
            "-b:a", "192k", "-ar", "44100", preparedAudio
        ])
        try requireStream(file: preparedAudio, type: "audio", ffprobe: ffprobe)
        try validatePlayable(preparedAudio, ffmpeg: ffmpeg)

        let videoFile = videoFolder + "/video.mp4"
        let audioFile = videoFolder + "/audio.mp3"
        // Only replace old files after BOTH new outputs have passed validation.
        // A failed conversion leaves previously downloaded media intact.
        for (prepared, final) in [(preparedVideo, videoFile), (preparedAudio, audioFile)] {
            if fm.fileExists(atPath: final) { try fm.removeItem(atPath: final) }
            try fm.moveItem(atPath: prepared, toPath: final)
        }
        try (link + "\n").write(
            toFile: videoFolder + "/source-url.txt", atomically: true, encoding: .utf8
        )

        // Attempt source captions before local speech recognition.
        var captionError = ""
        do {
            _ = try run(videoTool, youtubeOptions + [
                "--no-playlist", "--skip-download", "--no-progress",
                "--ffmpeg-location", ffmpegDir, "--write-subs", "--write-auto-subs",
                "--sub-langs", "en.*", "--convert-subs", "srt",
                "-P", staging, "-o", template, link
            ])
        } catch {
            captionError = error.localizedDescription
        }
        let captions = try fm.contentsOfDirectory(atPath: staging)
            .filter { $0.hasPrefix(originalName + ".") && $0.lowercased().hasSuffix(".srt") }
            .sorted { a, b in
                func rank(_ name: String) -> Int {
                    if name.hasSuffix(".en-orig.srt") { return 0 }
                    if name.hasSuffix(".en.srt") { return 1 }
                    if name.hasSuffix(".en-en.srt") { return 2 }
                    return 3
                }
                return rank(a) < rank(b)
            }
        let markdownFile = videoFolder + "/transcript.md"
        let statusFile = videoFolder + "/transcript-status.txt"
        var status: String
        var created = false
        for (index, caption) in captions.enumerated() {
            let staged = staging + "/" + caption
            let saved = videoFolder + "/captions" + (index == 0 ? "" : "-" + String(index + 1)) + ".srt"
            // Preserve source SRT; do not rewrite or overwrite it.
            if !fm.fileExists(atPath: saved) { try fm.copyItem(atPath: staged, toPath: saved) }
            guard !created else { continue }
            do {
                let raw = try String(contentsOfFile: staged, encoding: .utf8)
                let markdown = makeMarkdownTranscript(rawSRT: raw, title: cleanTitle,
                    sourceURL: link, captionName: URL(fileURLWithPath: saved).lastPathComponent)
                guard let body = markdown.components(separatedBy: "## Transcript\n\n").last,
                      !body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
                try markdown.write(toFile: markdownFile, atomically: true, encoding: .utf8)
                created = true
            } catch {
                captionError = error.localizedDescription
            }
        }
        if created {
            status = "TRANSCRIPT_CREATED_FROM_SOURCE_CAPTIONS\nTranscript: transcript.md"
        } else {
            do {
                let transcript = try localTranscription(
                    audioPath: audioFile, outputFolder: videoFolder, ffmpeg: ffmpeg
                )
                let displayTitle = cleanTitle.replacingOccurrences(of: "\n", with: " ")
                let markdown = "# " + displayTitle + "\n\n" +
                    "Platform: " + platform + "\n\n" +
                    "Source URL: " + link + "\n\n" +
                    "Transcript source: Local whisper.cpp speech recognition\n\n" +
                    "Processing: Generated from downloaded audio; machine transcription " +
                    "may contain errors and has not been independently verified.\n\n" +
                    "## Transcript\n\n" + transcript + "\n"
                try markdown.write(toFile: markdownFile, atomically: true, encoding: .utf8)
                status = "TRANSCRIPT_CREATED_FROM_LOCAL_AUDIO\nTranscript: transcript.md"
            } catch {
                // Do not claim a transcript when none exists or leave stale content.
                try? fm.removeItem(atPath: markdownFile)
                status = "TRANSCRIPT_NOT_CREATED\n" + error.localizedDescription
            }
        }
        if !captionError.isEmpty {
            status += "\nCaption retrieval note: " + String(captionError.suffix(500))
        }
        try ("Platform: " + platform + "\nSource: " + link + "\n" + status + "\n")
            .write(toFile: statusFile, atomically: true, encoding: .utf8)
        return videoFolder
    }

}

// Branding assets are loaded from the application Resources directory.
// Logo artwork remains separately owned and is not granted under the MIT code license.
@MainActor
final class DownloaderAppearance: ObservableObject {
    @Published var choice: String {
        didSet {
            UserDefaults.standard.set(choice, forKey: "hartbeatVideoAppearance")
            apply()
        }
    }

    init() {
        let saved = UserDefaults.standard.string(forKey: "hartbeatVideoAppearance") ?? "System"
        choice = ["System", "Light", "Dark"].contains(saved) ? saved : "System"
    }

    // Set the native AppKit appearance, so SwiftUI controls and window surfaces
    // agree. A nil appearance means follow the macOS system setting.
    func apply() {
        switch choice {
        case "Light": NSApp.appearance = NSAppearance(named: .aqua)
        case "Dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        default: NSApp.appearance = nil
        }
    }
}

struct HartBeatLogo: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let name = colorScheme == .dark ? "logo-dark" : "logo-light"
        if let imageURL = Bundle.main.url(forResource: name, withExtension: "png"),
           let image = NSImage(contentsOf: imageURL) {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .accessibilityLabel("HartBeat OS")
        } else {
            Text("HartBeat OS")
                .font(.title2.bold())
        }
    }
}

// ObservableObject-backed presentation flags avoid the SwiftUIMacros.StateMacro
// dependency that fails with some command-line Swift toolchains.
@MainActor
final class DownloaderPresentationState: ObservableObject {
    @Published var showLicense = false
    @Published var showAbout = false
}

struct AboutDownloaderView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var presentation = DownloaderPresentationState()
    private let website = URL(string: "https://hartbeatos.com")!
    private var repository: URL? {
        guard let file = Bundle.main.url(forResource: "repository-url", withExtension: "txt"),
              let raw = try? String(contentsOf: file, encoding: .utf8),
              let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme == "https", url.host?.lowercased() == "github.com",
              url.pathComponents.count >= 3,
              !url.path.contains("YOUR-ACCOUNT"), !url.path.contains("YOUR-REPO") else { return nil }
        return url
    }

    var body: some View {
        VStack(spacing: 14) {
            HartBeatLogo()
                .frame(width: 440, height: 145)
            Text("Video Downloader v" + hartBeatVideoVersion)
                .font(.headline)
            Text("Free macOS creator research utility")
                .foregroundStyle(.secondary)
            Text("Copyright © 2026 UpperStatus, Inc.")
                .font(.caption)
            Link("Visit HartBeatOS.com", destination: website)
            HStack(spacing: 18) {
                if let repository = repository {
                    Link("Check for Updates", destination: repository.appendingPathComponent("releases/latest"))
                    Link("Installation Instructions", destination: repository.appendingPathComponent("blob/main/INSTALL_MAC.md"))
                } else {
                    Text("GitHub update links: repository not configured")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Text("Application source code: MIT License. HartBeat OS names and logo artwork are not licensed under MIT. Third-party dependencies retain their own licenses.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text("Use only with content you own, are authorized to download, or are otherwise permitted to use. Respect copyright, platform terms and access controls.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("View MIT License") { presentation.showLicense.toggle() }
                Button("Close") { dismiss() }
            }
            if presentation.showLicense {
                ScrollView {
                    Text((Bundle.main.url(forResource: "LICENSE", withExtension: "txt")
                        .flatMap { try? String(contentsOf: $0, encoding: .utf8) }) ??
                        "License file unavailable. See bundled LICENSE.")
                        .font(.system(size: 11, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 180)
            }
        }
        .padding(24)
        .frame(width: 500)
    }
}

private func repositoryURL() -> URL? {
    guard let file = Bundle.main.url(forResource: "repository-url", withExtension: "txt"),
          let raw = try? String(contentsOf: file, encoding: .utf8),
          let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
          url.scheme == "https", url.host?.lowercased() == "github.com",
          url.pathComponents.count >= 3,
          !url.path.contains("YOUR-ACCOUNT"), !url.path.contains("YOUR-REPO") else { return nil }
    return url
}

struct ContentView: View {
    @StateObject private var model = VideoModel()
    @StateObject private var presentation = DownloaderPresentationState()
    @StateObject private var appearance = DownloaderAppearance()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HartBeatLogo()
                .frame(maxWidth: .infinity)
                .frame(height: 125)
                .accessibilityHidden(false)
            HStack(alignment: .firstTextBaseline) {
                Label("HartBeat OS Video Downloader", systemImage: "video")
                    .font(.title2.bold())
                Spacer()
                Button("About") { presentation.showAbout = true }
                Text("v" + hartBeatVideoVersion)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("Appearance")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("Appearance", selection: $appearance.choice) {
                    Text("System").tag("System")
                    Text("Light").tag("Light")
                    Text("Dark").tag("Dark")
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 215)
            }

            HStack {
                if let repository = repositoryURL() {
                    Link("Check for Updates", destination: repository.appendingPathComponent("releases/latest"))
                    Spacer()
                    Link("Installation Instructions", destination: repository.appendingPathComponent("blob/main/INSTALL_MAC.md"))
                } else {
                    Text("GitHub update links available after repository setup")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Text("1. Choose video source")
                .font(.headline)

            Picker("Source", selection: $model.platform) {
                Text("YouTube").tag("YouTube")
                Text("Instagram").tag("Instagram")
                Text("TikTok").tag("TikTok")
            }
            .pickerStyle(.radioGroup)
            .labelsHidden()

            Text("2. Paste video URL")
                .font(.headline)

            HStack {
                TextField("https://...", text: $model.url)
                    .textFieldStyle(.roundedBorder)

                Button(model.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Paste" : "Clear") {
                    model.pasteOrClearURL()
                }
            }

            Text("3. Destination folder")
                .font(.headline)

            HStack {
                Image(systemName: "folder")
                Text(model.folder)
                    .lineLimit(2)
                    .font(.caption)
                    .textSelection(.enabled)

                Spacer()

                Button("Choose...") {
                    model.chooseFolder()
                }
            }

            Text("The selected folder is remembered automatically.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            Button {
                model.download()
            } label: {
                Label(
                    model.busy ? "Downloading..." :
                        "Download Video + MP3 + Transcript",
                    systemImage: "arrow.down.circle"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.busy || model.url.isEmpty)

            if model.busy {
                ProgressView()
            }

            Text(model.status)
                .font(.caption)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)

        }
        .padding(24)
        .frame(width: 540)
        .sheet(isPresented: $presentation.showAbout) { AboutDownloaderView() }
        .onAppear { appearance.apply() }
    }
}

@main
struct HartBeatVideoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}
