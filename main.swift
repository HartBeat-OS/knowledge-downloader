import SwiftUI
import AppKit

// HartBeat OS Knowledge Downloader v1.7.9
// Version visible in application window for reproducible testing.
private let hartBeatVideoVersion = "1.7.9"


private extension FileManager {
    func replaceOrMoveValidated(_ source: String, to destination: String) throws {
        let old = destination + ".previous-" + UUID().uuidString
        let existed = fileExists(atPath: destination)
        if existed { try moveItem(atPath: destination, toPath: old) }
        do {
            try moveItem(atPath: source, toPath: destination)
            if existed { try? removeItem(atPath: old) }
        } catch {
            if existed { try? moveItem(atPath: old, toPath: destination) }
            throw error
        }
    }
}

@MainActor
final class VideoModel: ObservableObject {
    @Published var platform = "Instagram"
    @Published var url = ""
    @Published var folder: String
    @Published var busy = false
    @Published var status = "Ready to download"
    @Published var whisperReadiness = VideoModel.transcriptionReadiness()

    func refreshWhisper() { whisperReadiness = Self.transcriptionReadiness() }

    func chooseWhisperModel() {
        guard !busy else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = URL(fileURLWithPath: NSHomeDirectory() + "/.local/share/whisper.cpp/models")
        panel.prompt = "Use Model"
        if panel.runModal() == .OK, let selected = panel.url {
            guard Self.validModel(selected.path) else { status = "Choose a readable Whisper .bin model file."; return }
            UserDefaults.standard.set(selected.path, forKey: "whisperModelPath")
            refreshWhisper()
        }
    }

    func resetWhisperModel() {
        guard !busy else { return }
        UserDefaults.standard.removeObject(forKey: "whisperModelPath")
        refreshWhisper()
    }

    func transcriptOnly() {
        guard !busy else { return }
        refreshWhisper()
        guard Self.localWhisperModel() != nil else { status = "Choose an installed Whisper model first."; return }
        let picker = NSOpenPanel()
        picker.canChooseFiles = true
        picker.canChooseDirectories = false
        picker.allowsMultipleSelection = false
        picker.directoryURL = URL(fileURLWithPath: folder)
        picker.prompt = "Transcribe Media"
        guard picker.runModal() == .OK, let media = picker.url else { return }
        let parent = media.deletingLastPathComponent()
        let save = NSSavePanel()
        save.directoryURL = parent
        let canonical = parent.appendingPathComponent("transcript.md")
        save.nameFieldStringValue = FileManager.default.fileExists(atPath: canonical.path) ? "transcript-local.md" : "transcript.md"
        save.prompt = "Save Transcript"
        guard save.runModal() == .OK, let target = save.url, target.pathExtension.lowercased() == "md" else {
            status = "Choose a Markdown (.md) output file."; return
        }
        guard target.standardizedFileURL != media.standardizedFileURL else { status = "Output cannot replace input media."; return }
        busy = true
        status = "Transcribing existing media locally (no video download)..."
        Task.detached {
            do {
                let fm = FileManager.default
                guard let ffmpeg = ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"].first(where: { fm.isExecutableFile(atPath: $0) }) else {
                    throw NSError(domain: "HartBeatDownloader", code: 2, userInfo: [NSLocalizedDescriptionKey: "FFmpeg missing."])
                }
                let transcript = try Self.localTranscription(audioPath: media.path, outputFolder: parent.path, ffmpeg: ffmpeg)
                let title = media.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "\n", with: " ")
                let markdown = "# " + title + "\n\nTranscript source: Local whisper.cpp speech recognition of selected file. Machine-generated; not independently verified.\n\n## Transcript\n\n" + transcript + "\n"
                try markdown.write(to: target, atomically: true, encoding: .utf8)
                await MainActor.run {
                    self.busy = false
                    self.status = "Local transcript saved: " + target.lastPathComponent
                    NSWorkspace.shared.activateFileViewerSelecting([target])
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    self.status = "Local transcript failed: " + String(error.localizedDescription.suffix(500))
                }
            }
        }
    }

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
            ("TikTok", ["tiktok.com"]),
            ("Facebook", ["facebook.com", "fb.watch", "fb.com"]),
            ("X", ["x.com", "twitter.com"]),
            ("LinkedIn", ["linkedin.com"]),
            ("Reddit", ["reddit.com", "redd.it", "v.redd.it"]),
            ("Substack", ["substack.com"])
        ]
        for (name, hosts) in domains {
            if hosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
                return name
            }
        }
        return nil
    }

    func download() {
        guard !busy else { return }
        refreshWhisper()
        let link = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = URL(string: link),
              parsed.scheme == "https",
              let host = parsed.host?.lowercased() else {
            status = "Please enter a complete HTTPS video URL."
            return
        }

        guard let source = Self.detectedPlatform(for: host) else {
            status = "Unsupported URL. Paste a link from a listed platform (Substack experimental)."
            return
        }

        // Instagram profile feeds and /reels/ collections can contain many posts.
        // A single-video download must use an individual reel/post URL.
        if source == "Instagram" {
            let segments = parsed.path.split(separator: "/").map { String($0).lowercased() }
            let singlePost = segments.count >= 2 &&
                ["reel", "p", "tv"].contains(segments[0]) &&
                !segments[1].isEmpty
            guard singlePost else {
                status = "Instagram: paste a direct Reel or Post URL (/reel/ or /p/), not a profile or Reels collection."
                return
            }
        }

        // Explicitly recognize hosted Substack newsletters as an experimental source.
        // A publication's custom domain cannot be safely identified by hostname alone.
        // Update the visible radio selection before starting the download.
        platform = source
        let destination = folder
        let authEnabled = UserDefaults.standard.bool(forKey: "browserAuthenticationEnabled")
        let authBrowser = UserDefaults.standard.string(forKey: "browserAuthenticationBrowser") ?? "chrome"
        let authProfile = UserDefaults.standard.string(forKey: "browserAuthenticationProfile") ?? "Default"
        busy = true
        status = "Downloading video and checking captions..."

        Task.detached {
            do {
                let savedFolder = try Self.performDownload(
                    link: link,
                    platform: source,
                    destination: destination,
                    browserAuthentication: authEnabled ? (authBrowser, authProfile) : nil
                )

                await MainActor.run {
                    let report = (try? String(contentsOfFile: savedFolder + "/transcript-status.txt", encoding: .utf8)) ?? ""
                    if report.contains("TRANSCRIPT_CREATED_FROM_SOURCE_CAPTIONS") {
                        self.status = "Media saved. Transcript created from source captions."
                    } else if report.contains("TRANSCRIPT_CREATED_FROM_LOCAL_AUDIO") {
                        self.status = "Media saved. Transcript generated locally."
                    } else {
                        self.status = "Media saved; transcript not created. See transcript-status.txt or use Generate Transcript Only."
                    }
                    self.busy = false
                    NSWorkspace.shared.open(
                        URL(fileURLWithPath: savedFolder)
                    )
                }
            } catch {
                await MainActor.run {
                    let detail = error.localizedDescription
                    if source == "Substack" && detail.contains("Unable to extract json string") {
                        self.status = "Substack extractor compatibility issue: yt-dlp cannot read this post's media metadata. See Instructions > Troubleshooting; Substack remains experimental."
                    } else if detail.localizedCaseInsensitiveContains("authentication is required") || detail.localizedCaseInsensitiveContains("log in for access") {
                        self.status = "This post requires an authorized login. In About > Software & Dependencies, enable optional Browser Authentication and select the signed-in browser/profile. See Instructions > Troubleshooting."
                    } else if detail.localizedCaseInsensitiveContains("could not find") && detail.localizedCaseInsensitiveContains("cookies") {
                        self.status = "Chrome cookies not accessible. Confirm the browser profile and review Instructions > Troubleshooting."
                    } else if source == "Instagram" && detail.contains("No video formats found") {
                        self.status = "Instagram couldn't provide video for this post. Update yt-dlp (brew update && brew upgrade yt-dlp), then retry a public single Reel/Post URL. If it still fails, the post may be restricted or the extractor may need an upstream fix."
                    } else {
                        self.status = "Download failed: " + String(detail.suffix(500))
                    }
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
    nonisolated static func validModel(_ path: String) -> Bool {
        let fm = FileManager.default
        var directory: ObjCBool = false
        return path.lowercased().hasSuffix(".bin") && fm.fileExists(atPath: path, isDirectory: &directory)
            && !directory.boolValue && fm.isReadableFile(atPath: path)
    }

    nonisolated static func localWhisperModel() -> String? {
        let fm = FileManager.default
        let home = NSHomeDirectory()
        // Explicit saved selection takes precedence; report a missing selection rather than silently switching.
        if let selected = UserDefaults.standard.string(forKey: "whisperModelPath"), !selected.isEmpty {
            return validModel(selected) ? selected : nil
        }
        if let configured = ProcessInfo.processInfo.environment["HARTBEAT_WHISPER_MODEL"], validModel(configured) {
            return configured
        }
        let dirs = [home + "/.local/share/whisper.cpp/models", home + "/whisper.cpp/models",
                    home + "/Library/Application Support/whisper.cpp/models", "/opt/homebrew/share/whisper-cpp/models",
                    "/usr/local/share/whisper-cpp/models"]
        for name in ["ggml-base.bin", "ggml-base.en.bin", "ggml-small.bin", "ggml-small.en.bin", "ggml-tiny.bin", "ggml-tiny.en.bin"] {
            for dir in dirs where validModel(dir + "/" + name) { return dir + "/" + name }
        }
        for dir in dirs {
            let names = (try? fm.contentsOfDirectory(atPath: dir)) ?? []
            if let name = names.sorted().first(where: { $0.hasPrefix("ggml-") && !$0.contains("encoder") && validModel(dir + "/" + $0) }) {
                return dir + "/" + name
            }
        }
        return nil
    }

    nonisolated static func transcriptionReadiness() -> String {
        let fm = FileManager.default
        guard ["/opt/homebrew/bin/whisper-cli", "/usr/local/bin/whisper-cli"].contains(where: { fm.isExecutableFile(atPath: $0) }) else { return "Local Whisper: CLI missing" }
        guard ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"].contains(where: { fm.isExecutableFile(atPath: $0) }) else { return "Local Whisper: FFmpeg missing" }
        guard let model = localWhisperModel() else { return "Local Whisper: select an installed model" }
        return "Local Whisper: " + URL(fileURLWithPath: model).lastPathComponent + " detected (not yet tested)"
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
                NSLocalizedDescriptionKey: "Whisper model missing. Choose a compatible model using Choose Whisper Model or Auto."
            ])
        }
        // whisper.cpp expects 16 kHz, mono WAV; keep the user's original MP3.
        let scratch = fm.temporaryDirectory.appendingPathComponent("hartbeat-whisper-" + UUID().uuidString)
        try fm.createDirectory(at: scratch, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: scratch) }
        let wav = scratch.appendingPathComponent("audio.wav").path
        let prefix = scratch.appendingPathComponent("transcript").path
        _ = try run(ffmpeg, ["-nostdin", "-y", "-i", audioPath,
                             "-ar", "16000", "-ac", "1", "-c:a", "pcm_s16le", wav])
        let language = URL(fileURLWithPath: model).lastPathComponent.contains(".en") ? "en" : "auto"
        _ = try run(binary, ["-m", model, "-f", wav, "-l", language, "-otxt", "-of", prefix])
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
        destination: String,
        browserAuthentication: (browser: String, profile: String)? = nil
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

        let denoPath = tools.map { $0 + "/deno" }.first(where: { fm.isExecutableFile(atPath: $0) })
        let youtubeOptions: [String] = platform == "YouTube" && denoPath != nil ? [
            "--js-runtimes", "deno:" + denoPath!, "--remote-components", "ejs:npm"
        ] : []
        if platform == "YouTube" && denoPath == nil {
            throw NSError(domain: "HartBeatDownloader", code: 4, userInfo: [
                NSLocalizedDescriptionKey: "Deno not found. Run: brew install deno"
            ])
        }
        // Authentication is strictly opt-in. No cookie file or password is saved by the app.
        // yt-dlp accesses the selected browser's local session and macOS may ask for consent.
        var authenticationOptions: [String] = []
        if let auth = browserAuthentication {
            let allowedBrowsers = ["chrome", "safari", "firefox", "brave", "edge"]
            guard allowedBrowsers.contains(auth.browser),
                  !auth.profile.contains(":"), !auth.profile.contains("/"),
                  !auth.profile.contains("\\"), auth.profile.count <= 80 else {
                throw NSError(domain: "HartBeatDownloader", code: 31, userInfo: [
                    NSLocalizedDescriptionKey: "Invalid browser authentication configuration."
                ])
            }
            let browserArg = auth.browser == "safari" ? auth.browser : auth.browser + ":" + auth.profile
            authenticationOptions = ["--cookies-from-browser", browserArg]
        }
        let template = "%(title).140B [%(id)s].%(ext)s"
        let output = try run(videoTool, youtubeOptions + authenticationOptions + [
            "--no-playlist", "--no-progress", "--ffmpeg-location", ffmpegDir,
            "--no-write-subs", "--no-write-auto-subs",
            // Prefer media already containing sound, then merge video+audio.
            "-f", "b[ext=mp4][acodec!=none]/bv*[ext=mp4]+ba[ext=m4a]/bv*+ba/best/bestaudio",
            "--merge-output-format", "mp4",
            "--print", "after_move:filepath", "-P", staging, "-o", template, link
        ])
        let candidates = output.components(separatedBy: .newlines)
            .filter { $0.hasPrefix(staging + "/") && fm.fileExists(atPath: $0) }
        guard candidates.count <= 1 else {
            throw NSError(domain: "HartBeatDownloader", code: 25, userInfo: [
                NSLocalizedDescriptionKey: "This link returned multiple videos. Paste a direct link to one post instead."
            ])
        }
        guard let videoPath = candidates.first else {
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
        // Distinguish video+audio, silent video, and audio-only sources.
        func hasStream(_ file: String, _ kind: String) -> Bool {
            (try? requireStream(file: file, type: kind, ffprobe: ffprobe)) != nil
        }
        let hasVideo = hasStream(videoPath, "video")
        let hasAudio = hasStream(videoPath, "audio")
        guard hasVideo || hasAudio else {
            throw NSError(domain: "HartBeatDownloader", code: 22, userInfo: [
                NSLocalizedDescriptionKey: "No usable media streams were found."
            ])
        }
        let videoFile = videoFolder + "/video.mp4"
        let audioFile = videoFolder + "/audio.mp3"
        var mediaNote = ""
        if hasVideo {
            // Normalize to widely playable H.264/AAC, including YouTube codecs.
            let normalized = staging + "/.validated-video.mp4"
            var args = ["-nostdin", "-y", "-v", "error", "-xerror", "-i", videoPath,
                        "-map", "0:v:0"]
            if hasAudio { args += ["-map", "0:a:0"] }
            args += ["-c:v", "libx264", "-preset", "medium", "-crf", "20",
                     "-pix_fmt", "yuv420p", "-tag:v", "avc1"]
            if hasAudio { args += ["-c:a", "aac", "-b:a", "192k", "-ar", "44100"] }
            else { args += ["-an"] }
            args += ["-movflags", "+faststart", normalized]
            _ = try run(ffmpeg, args)
            try requireStream(file: normalized, type: "video", ffprobe: ffprobe)
            try validatePlayable(normalized, ffmpeg: ffmpeg)
            // Only replace the destination once the new media has passed validation.
            _ = try fm.replaceOrMoveValidated(normalized, to: videoFile)
            if !hasAudio { mediaNote = "Silent video: no audio stream; no MP3 generated." }
        } else {
            mediaNote = "Audio-only source: no MP4 generated."
            try? fm.removeItem(atPath: videoFile)
        }
        if hasAudio {
            let preparedAudio = staging + "/.validated-audio.mp3"
            _ = try run(ffmpeg, ["-nostdin", "-y", "-v", "error", "-xerror", "-i", videoPath,
                                 "-map", "0:a:0", "-vn", "-c:a", "libmp3lame", "-b:a", "192k",
                                 "-ar", "44100", preparedAudio])
            try requireStream(file: preparedAudio, type: "audio", ffprobe: ffprobe)
            try validatePlayable(preparedAudio, ffmpeg: ffmpeg)
            _ = try fm.replaceOrMoveValidated(preparedAudio, to: audioFile)
        } else { try? fm.removeItem(atPath: audioFile) }
        try (link + "\n").write(
            toFile: videoFolder + "/source-url.txt", atomically: true, encoding: .utf8
        )
        try (mediaNote + "\n").write(
            toFile: videoFolder + "/media-status.txt", atomically: true, encoding: .utf8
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
                guard hasAudio else {
                    throw NSError(domain: "HartBeatDownloader", code: 24, userInfo: [
                        NSLocalizedDescriptionKey: "Silent video has no audio to transcribe."
                    ])
                }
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
    @Published var showDependencies = false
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
            Text("Knowledge Downloader v" + hartBeatVideoVersion)
                .font(.headline)
            Text("Turn Content Into Intelligence.")
                .foregroundStyle(.secondary)
            Text("Copyright © 2026 UpperStatus, Inc.")
                .font(.caption)
            Link("Visit HartBeatOS.com", destination: website)
            Button("Software & Dependencies") { presentation.showDependencies = true }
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
        .sheet(isPresented: $presentation.showDependencies) { DependenciesView() }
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


// Read-only dependency diagnostics. Install/update commands are intentionally
// copied for review, never executed by the app.
struct DependencyInfo: Identifiable {
    let id: String
    let description: String
    let installed: String
    let required: Bool
}

@MainActor
final class DependencyInspector: ObservableObject {
    @Published var entries: [DependencyInfo] = []
    @Published var checkedAt = "Not checked"

    init() { refresh() }

    private func binary(_ name: String) -> String? {
        let fm = FileManager.default
        return ["/opt/homebrew/bin/" + name, "/usr/local/bin/" + name]
            .first(where: { fm.isExecutableFile(atPath: $0) })
    }

    private func output(_ executable: String, _ args: [String]) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return "Unable to read version" }
            let line = String(decoding: data, as: UTF8.self)
                .components(separatedBy: .newlines).first ?? ""
            return line.isEmpty ? "Installed" : String(line.prefix(110))
        } catch { return "Unable to read version" }
    }

    func refresh() {
        func status(_ name: String, _ args: [String] = ["--version"]) -> String {
            guard let path = binary(name) else { return "Missing" }
            return output(path, args)
        }
        let swiftPath = "/usr/bin/xcrun"
        let swiftStatus = FileManager.default.isExecutableFile(atPath: swiftPath)
            ? output(swiftPath, ["swiftc", "--version"]) : "Missing"
        let fm = FileManager.default
        let home = NSHomeDirectory()
        let detectedModel = VideoModel.localWhisperModel()
        entries = [
            DependencyInfo(id: "Swift", description: "Needed to build from source", installed: swiftStatus, required: true),
            DependencyInfo(id: "yt-dlp", description: "Video extractor", installed: status("yt-dlp"), required: true),
            DependencyInfo(id: "FFmpeg", description: "Video/audio processing", installed: status("ffmpeg", ["-version"]), required: true),
            DependencyInfo(id: "FFprobe", description: "Media validation", installed: status("ffprobe", ["-version"]), required: true),
            DependencyInfo(id: "Deno", description: "Required for current YouTube downloads", installed: status("deno"), required: true),
            DependencyInfo(id: "whisper-cli", description: "Optional local transcription", installed: status("whisper-cli", ["--help"]), required: false),
            DependencyInfo(id: "Whisper model", description: "Optional local transcription model", installed: detectedModel.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Not configured", required: false)
        ]
        checkedAt = "Checked just now"
    }
}

struct DependenciesView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var inspector = DependencyInspector()
    @AppStorage("browserAuthenticationEnabled") private var browserAuthenticationEnabled = false
    @AppStorage("browserAuthenticationBrowser") private var browserAuthenticationBrowser = "chrome"
    @AppStorage("browserAuthenticationProfile") private var browserAuthenticationProfile = "Default"
    private let install = "brew install yt-dlp ffmpeg deno"
    private let update = "brew update && brew upgrade yt-dlp ffmpeg deno"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Dependencies & Updates").font(.title2.bold())
                Spacer()
                Button("Refresh") { inspector.refresh() }
                Button("Close") { dismiss() }
            }
            Text("Installed versions are detected locally. This app does not silently install or upgrade software.")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(inspector.entries) { item in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.id).font(.headline)
                                Text(item.description).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(item.installed)
                                .font(.caption.monospaced())
                                .lineLimit(2)
                                .frame(maxWidth: 220, alignment: .trailing)
                                .foregroundStyle(item.installed == "Missing" && item.required ? Color.red : Color.secondary)
                        }
                        Divider()
                    }
                }
            }.frame(height: 215)
            Divider()
            Text("Browser Authentication (optional)").font(.headline)
            Toggle("Use my signed-in browser session for downloads", isOn: $browserAuthenticationEnabled)
            HStack {
                Picker("Browser", selection: $browserAuthenticationBrowser) {
                    Text("Chrome").tag("chrome")
                    Text("Safari").tag("safari")
                    Text("Firefox").tag("firefox")
                    Text("Brave").tag("brave")
                    Text("Edge").tag("edge")
                }.frame(width: 230)
                if browserAuthenticationBrowser != "safari" {
                    TextField("Profile (e.g. Profile 3)", text: $browserAuthenticationProfile)
                        .textFieldStyle(.roundedBorder)
                }
            }.disabled(!browserAuthenticationEnabled)
            Text("Off by default. Browser cookies contain sensitive login sessions. yt-dlp reads them locally with your permission; macOS may request Keychain access. HartBeat OS does not export or store cookies. The downloader app may need additional macOS permissions for some browsers. Use only for content your account is permitted to access.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Text("An installed version is not a guarantee of platform compatibility. Check GitHub Issues if a site changes.")
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("Copy Install Command") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(install, forType: .string) }
                Button("Copy Update Command") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(update, forType: .string) }
            }
            if let repo = repositoryURL() {
                Link("Full Installation Guide", destination: repo.appendingPathComponent("blob/main/INSTALL_MAC.md"))
            }
            Text("Paste commands into Terminal after reviewing them. Install Homebrew from brew.sh first; optional Whisper needs a separate compatible model.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(20).frame(width: 610)
    }
}

struct ContentView: View {
    @StateObject private var model = VideoModel()
    @StateObject private var presentation = DownloaderPresentationState()
    @StateObject private var appearance = DownloaderAppearance()
    private let platforms = ["YouTube", "Facebook", "Instagram", "X", "TikTok", "LinkedIn", "Reddit", "Substack"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HartBeatLogo().frame(maxWidth: .infinity).frame(height: 115)
            Text("HartBeat OS Knowledge Downloader")
                .font(.title2.bold()).frame(maxWidth: .infinity)
            Text("v" + hartBeatVideoVersion).font(.caption)
                .foregroundStyle(.secondary).frame(maxWidth: .infinity)
            HStack {
                Text("Appearance").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Picker("Appearance", selection: $appearance.choice) {
                    Text("System").tag("System")
                    Text("Light").tag("Light")
                    Text("Dark").tag("Dark")
                }.pickerStyle(.segmented).labelsHidden().frame(width: 215)
            }
            Divider()
            Text("1. Choose video source").font(.headline)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 6) {
                ForEach(platforms, id: \.self) { item in
                    Button {
                        model.platform = item
                    } label: {
                        HStack {
                            Image(systemName: model.platform == item ? "largecircle.fill.circle" : "circle")
                            Text(item == "Substack" ? "Substack (experimental)" : (item == "X" ? "X (Twitter)" : item))
                            Spacer(minLength: 0)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.plain).padding(5)
                }
            }
            Text("2. Paste video URL").font(.headline)
            HStack {
                TextField("https://...", text: $model.url).textFieldStyle(.roundedBorder)
                    .onChange(of: model.url) { newValue in
                        if let url = URL(string: newValue.trimmingCharacters(in: .whitespacesAndNewlines)),
                           url.scheme == "https", let host = url.host,
                           let detected = VideoModel.detectedPlatform(for: host.lowercased()) {
                            model.platform = detected
                        }
                    }
                Button(model.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Paste" : "Clear") {
                    model.pasteOrClearURL()
                }
            }
            Text("3. Destination folder").font(.headline)
            HStack {
                Image(systemName: "folder")
                Text(model.folder).lineLimit(2).font(.caption).textSelection(.enabled)
                Spacer()
                Button("Choose...") { model.chooseFolder() }
            }
            Text("The selected folder is remembered; deleted folders are recreated when downloading.")
                .font(.caption).foregroundStyle(.secondary)
            Divider()
            Button { model.download() } label: {
                Label(model.busy ? "Downloading..." : "Download Video + MP3 + Transcript",
                      systemImage: "arrow.down.circle").frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).disabled(model.busy || model.url.isEmpty)
            HStack {
                Button("Generate Transcript Only...") { model.transcriptOnly() }
                Spacer()
                Button("Choose Whisper Model...") { model.chooseWhisperModel() }
                Button("Auto") { model.resetWhisperModel() }
            }.disabled(model.busy)
            HStack {
                Text(model.whisperReadiness).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Refresh") { model.refreshWhisper() }.disabled(model.busy)
            }
            if model.busy { ProgressView() }
            Text(model.status).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            HStack {
                Spacer()
                if let repo = repositoryURL() {
                    Link("Instructions", destination: repo.appendingPathComponent("blob/main/INSTALL_MAC.md"))
                }
                Button("About") { presentation.showAbout = true }
            }.font(.caption)
        }
        .padding(22).frame(width: 560)
        .sheet(isPresented: $presentation.showAbout) { AboutDownloaderView() }
        .onAppear { appearance.apply(); model.refreshWhisper() }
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
