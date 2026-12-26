import SwiftUI
import AppKit

// HartBeat OS Knowledge Harvester v1.8.4 RC6
// Version visible in application window for reproducible testing.
private let hartBeatVideoVersion = InstalledRelease().label + (InstalledRelease().candidate.isEmpty ? "" : " (" + InstalledRelease().candidate + ")")


typealias VideoReadyHandler = @MainActor @Sendable (URL, String, ProcessingSession) -> Void

@MainActor
final class VideoModel: ObservableObject {
    @Published var platform = "Screen Capture"
    @Published var url = "" {
        didSet {
            if url != oldValue {
                let link = url.trimmingCharacters(in: .whitespacesAndNewlines)
                if let parsed = URL(string: link), parsed.scheme?.lowercased() == "https",
                   let host = parsed.host, let detected = Self.detectedPlatform(for: host.lowercased()) {
                    platform = detected
                } else {
                    platform = "Screen Capture"
                }
            }
        }
    }
    @Published private(set) var masterFolder: String
    var folder: String { LibraryDestination.library(in: masterFolder).path }
    @Published var busy = false { didSet { if !busy { processing = nil } } }
    @Published private(set) var processing: ProcessingSession?
    @Published var status = "Ready to download"
    @Published var showCaptureFallback = false
    private var pendingCaptureFallbackURL: String?
    @Published var showWhisperSettings = false
    var initialModelCheck = false
    @Published var isCapturing = false
    private var captureCoordinator: AnyObject?
    @Published var isCapturingSystemAudio = false
    private var systemAudioCoordinator: AnyObject?
    @Published var whisperReadiness = "Local Whisper: checking…"
    private var whisperReadinessRevision = 0

    func refreshWhisper() {
        whisperReadinessRevision += 1
        whisperReadiness = Self.transcriptionReadiness()
    }

    // Model discovery may touch external or slow volumes. Do not block the initial UI.
    func refreshWhisperOnLaunch() {
        guard !initialModelCheck else { return }
        initialModelCheck = true
        let revision = whisperReadinessRevision
        Task {
            let readiness = await Task.detached(priority: .utility) {
                VideoModel.transcriptionReadiness()
            }.value
            guard self.whisperReadinessRevision == revision else { return }
            self.whisperReadiness = readiness
        }
    }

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
        guard Self.localWhisperModel() != nil else { status = "Install a Whisper model in Settings."; showWhisperSettings = true; return }
        let picker = NSOpenPanel()
        picker.canChooseFiles = true
        picker.canChooseDirectories = false
        picker.allowsMultipleSelection = false
        picker.directoryURL = URL(fileURLWithPath: folder)
        picker.prompt = "Transcribe Media"
        guard picker.runModal() == .OK, let media = picker.url else { return }
        guard let destination = preparedLibrary() else { return }
        busy = true
        status = "Transcribing existing media locally (no video download)..."
        let session = ProcessingSession("Preparing local media transcription")
        processing = session
        Task.detached {
            do {
                let fm = FileManager.default
                guard let ffmpeg = ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"].first(where: { fm.isExecutableFile(atPath: $0) }) else {
                    throw NSError(domain: "HartBeatDownloader", code: 2, userInfo: [NSLocalizedDescriptionKey: "FFmpeg missing."])
                }
                let transcript = try Self.localTranscription(audioPath: media.path, outputFolder: destination, ffmpeg: ffmpeg, session: session)
                session.begin("Saving transcript")
                let root = try LibraryDestination.prepare(path: destination)
                let actualMedia = media.standardizedFileURL.resolvingSymlinksInPath()
                let parent = actualMedia.deletingLastPathComponent()
                let outputFolder: URL
                if LibraryDestination.contains(parent, in: root) || parent.path == root.path {
                    outputFolder = parent
                } else {
                    let local = root.appendingPathComponent("Local Media", isDirectory: true)
                    try CreatorLibraryStorage.directory(local)
                    let name = CreatorLibraryStorage.safeName(media.deletingPathExtension().lastPathComponent, fallback: "Local media")
                    outputFolder = try LibraryDestination.createNumberedDirectory(in: local, base: name)
                }
                let output = try LibraryDestination.nextTranscript(in: outputFolder)
                let title = media.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "\n", with: " ")
                let markdown = "# " + title + "\n\nTranscript source: Local whisper.cpp speech recognition of selected file. Machine-generated; not independently verified.\n\n## Transcript\n\n" + transcript + "\n"
                try Data(markdown.utf8).write(to: output, options: .withoutOverwriting)
                await MainActor.run {
                    self.busy = false
                    self.status = "Local transcript saved: " + output.lastPathComponent
                    NSWorkspace.shared.activateFileViewerSelecting([output])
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
        let defaults = UserDefaults.standard
        masterFolder = LibraryDestination.restoredMaster(
            saved: defaults.string(forKey: LibraryDestination.masterKey),
            legacy: defaults.string(forKey: LibraryDestination.legacyKey),
            downloads: NSHomeDirectory() + "/Downloads")
        defaults.set(masterFolder, forKey: LibraryDestination.masterKey)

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
        panel.prompt = "Use Parent Folder"
        panel.message = "Choose the parent location for " + LibraryDestination.name + "."
        panel.directoryURL = URL(fileURLWithPath: masterFolder)

        if panel.runModal() == .OK, let selected = panel.url {
            let master = LibraryDestination.master(from: selected.path)
            do {
                _ = try LibraryDestination.prepare(LibraryDestination.library(in: master))
                masterFolder = master
                UserDefaults.standard.set(masterFolder, forKey: LibraryDestination.masterKey)
                status = "Library destination updated."
            } catch {
                status = "Cannot use master destination: " + error.localizedDescription
                let alert = NSAlert()
                alert.messageText = "Cannot use master destination"
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
    }

    private func preparedLibrary() -> String? {
        do { return try LibraryDestination.prepare(path: folder).path }
        catch { status = "Library unavailable: " + error.localizedDescription; return nil }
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
        CaptureSource.detectedPlatform(for: host)
    }

    // Only an explicitly accepted failed-download fallback supplies a prefilled URL.
    private func offerScreenCaptureFallback(for failedURL: String) {
        pendingCaptureFallbackURL = failedURL
        showCaptureFallback = true
    }

    func takeCaptureFallbackURL() -> String {
        defer { pendingCaptureFallbackURL = nil }
        return pendingCaptureFallbackURL ?? ""
    }

    func beginScreenCapture(sourceURL: String = "", onVideoReady: VideoReadyHandler? = nil) {
        guard !busy else { return }
        guard #available(macOS 15.0, *) else {
            status = "Screen Capture requires macOS 15 or later. Direct downloads remain available."
            return
        }
        // Screen pixels do not identify a website. Confirm provenance before
        // recording and never infer a platform from the former default radio.
        let suppliedURL = sourceURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let alert = NSAlert()
        alert.messageText = "Screen Capture"
        alert.informativeText = "Name the recording to create its folder. Choose or type any source, or leave it blank to identify the source from the optional URL. Only record material you are authorized to record. Other apps' system audio and visible content may be included. Mute unrelated sound and notifications. Microphone is off unless enabled."
        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 150))
        let titleLabel = NSTextField(labelWithString: "Recording name (folder name)")
        titleLabel.frame = NSRect(x: 0, y: 130, width: 400, height: 18)
        let input = NSTextField(string: "")
        input.placeholderString = "e.g. Building Your First AI Agent"
        input.frame = NSRect(x: 0, y: 101, width: 400, height: 24)
        let sourceLabel = NSTextField(labelWithString: "Source (choose or type any name)")
        sourceLabel.frame = NSRect(x: 0, y: 79, width: 400, height: 18)
        let sourcePicker = NSComboBox(frame: NSRect(x: 0, y: 50, width: 400, height: 25))
        sourcePicker.isEditable = true
        sourcePicker.completes = false
        sourcePicker.numberOfVisibleItems = 10
        sourcePicker.addItems(withObjectValues: CaptureSource.suggestions)
        sourcePicker.placeholderString = "e.g. Google Webinar, Website, or leave blank"
        sourcePicker.stringValue = ""
        let linkLabel = NSTextField(labelWithString: "Source URL (optional)")
        linkLabel.frame = NSRect(x: 0, y: 28, width: 400, height: 18)
        let linkField = NSTextField(string: suppliedURL)
        linkField.placeholderString = "https://..."
        linkField.frame = NSRect(x: 0, y: 0, width: 400, height: 24)
        let controls: [NSView] = [titleLabel, input, sourceLabel, sourcePicker, linkLabel, linkField]
        for view in controls { accessory.addSubview(view) }
        alert.accessoryView = accessory
        alert.addButton(withTitle: "Choose Capture Mode")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let cleanURL = linkField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsed = URL(string: cleanURL)
        guard CaptureSource.validReference(cleanURL) else {
            status = "Enter a complete HTTP or HTTPS source URL without embedded credentials, or leave it blank."
            return
        }
        var chosen = sourcePicker.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard CaptureSource.validLabel(chosen) else {
            status = "Use a single-line source name of up to 160 characters."
            return
        }
        let detected = (parsed?.host).flatMap { Self.detectedPlatform(for: $0.lowercased()) }
        if let detected, let selected = CaptureSource.knownPlatform(named: chosen), selected != detected {
            let confirmation = NSAlert()
            confirmation.messageText = "Confirm recording source"
            confirmation.informativeText = "The URL belongs to " + detected + ", but you entered " + selected + ". Use the detected source or cancel to correct the source."
            confirmation.addButton(withTitle: "Use " + detected)
            confirmation.addButton(withTitle: "Cancel")
            guard confirmation.runModal() == .alertFirstButtonReturn else {
                status = "Screen capture cancelled. Correct the source and try again."
                return
            }
            chosen = detected
        }
        let source = CaptureSource.resolve(label: chosen, reference: cleanURL)
        let typedTitle = input.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typedTitle.isEmpty else {
            status = "Enter a recording name to create its folder, then try Screen Capture again."
            return
        }
        guard let destination = preparedLibrary() else { return }
        let recordingTitle = typedTitle
        // Keep recording provenance separate from the direct-download form.
        busy = true
        status = "Choose Selected Region, Full Screen or Window; cursor and microphone are optional."
        let coordinator = CaptureCoordinator(destination: destination, source: source,
                                             sourceURL: cleanURL, title: recordingTitle,
            update: { [weak self] message, recording in
                self?.status = message
                self?.isCapturing = recording
            },
            complete: { [weak self] result, partial in
                guard let self else { return }
                self.captureCoordinator = nil
                self.isCapturing = false
                switch result {
                case .success(nil):
                    self.busy = false
                    self.status = "Exited Screen Capture. Nothing recorded."
                case .failure(let error):
                    self.busy = false
                    self.status = "Screen capture failed: " + error.localizedDescription
                    if let partial { NSWorkspace.shared.open(partial.folder) }
                case .success(.some(let job)):
                    self.status = "Validating video, extracting audio and transcribing locally…"
                    let session = ProcessingSession("Preparing screen recording")
                    self.processing = session
                    Task.detached {
                        do {
                            let transcribed = try job.process(session: session)
                            await MainActor.run {
                                self.busy = false
                                self.status = transcribed ? "Screen recording, audio and transcript saved." :
                                    "Screen recording saved; transcript not created. See status files or use Local Media — Generate Transcript Only."
                                if let onVideoReady {
                                    onVideoReady(job.folder.appendingPathComponent("video.mp4"), destination, session)
                                } else { NSWorkspace.shared.open(job.folder) }
                            }
                        } catch {
                            try? job.writeStatus("PROCESSING_FAILED\n" + error.localizedDescription + "\nRecording retained.", file: "media-status.txt")
                            await MainActor.run {
                                self.busy = false
                                self.status = "Capture processing failed. Recording retained: " + error.localizedDescription
                                NSWorkspace.shared.open(job.folder)
                            }
                        }
                    }
                }
            })
        captureCoordinator = coordinator
        coordinator.select()
    }

    func beginSystemAudioCapture() {
        guard !busy else { return }
        guard #available(macOS 14.2, *) else {
            status = "System Audio Capture requires macOS 14.2 or later."
            return
        }
        let alert = NSAlert()
        alert.messageText = "System Audio Capture"
        alert.informativeText = "Record sound playing on your computer, from any supported app or source. No screen video or microphone is recorded. Other apps and notifications may be included. Only record audio you are authorized to record."
        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 132))
        let titleLabel = NSTextField(labelWithString: "Recording name (folder name)")
        titleLabel.frame = NSRect(x: 0, y: 110, width: 400, height: 18)
        let title = NSTextField(string: "")
        title.placeholderString = "e.g. AI Research Podcast"
        title.frame = NSRect(x: 0, y: 82, width: 400, height: 24)
        let sourceLabel = NSTextField(labelWithString: "Source (optional)")
        sourceLabel.frame = NSRect(x: 0, y: 60, width: 400, height: 18)
        let source = NSTextField(string: "")
        source.placeholderString = "e.g. Podcast, Internet Radio, Music, Game, Other"
        source.frame = NSRect(x: 0, y: 32, width: 400, height: 24)
        let transcribe = NSButton(checkboxWithTitle: "Generate transcript (speech)", target: nil, action: nil)
        transcribe.state = .on
        transcribe.frame = NSRect(x: 0, y: 0, width: 400, height: 22)
        for view in [titleLabel, title, sourceLabel, source, transcribe] as [NSView] {
            accessory.addSubview(view)
        }
        alert.accessoryView = accessory
        alert.addButton(withTitle: "Start Recording")
        alert.addButton(withTitle: "Exit Capture").keyEquivalent = "\u{1b}"
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let recordingName = title.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let sourceName = source.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !recordingName.isEmpty, CaptureSource.validLabel(sourceName) else {
            status = "Enter a recording name and a single-line source name (optional)."
            return
        }
        let attributed = CaptureSource(name: sourceName.isEmpty ? "Unspecified" : sourceName,
                                       platform: "System Audio",
                                       attribution: sourceName.isEmpty ? "unspecified" : "user_entered")
        do {
            guard let destination = preparedLibrary() else { return }
            let capture = try CaptureJob.make(destination: destination, source: attributed, sourceURL: "",
                                              title: recordingName, microphoneRequested: false, audioOnly: true)
            let job = SystemAudioJob(capture: capture, transcribe: transcribe.state == .on)
            let metadata: [String: Any] = [
                "method": "system-audio-capture", "capture_id": capture.captureID.uuidString,
                "recording_title": capture.title, "source_name": attributed.name,
                "platform": attributed.platform, "source_attribution": attributed.attribution,
                "source_url": "", "microphone_enabled": false, "screen_video_enabled": false,
                "transcript_requested": job.transcribe,
                "requested_at": ISO8601DateFormatter().string(from: Date())
            ]
            try JSONSerialization.data(withJSONObject: metadata, options: [.prettyPrinted, .sortedKeys])
                .write(to: capture.folder.appendingPathComponent("capture-metadata.json"), options: .atomic)
            busy = true
            status = "Starting system audio capture. Approve macOS permission if requested."
            let coordinator = SystemAudioCoordinator(job: job, update: { [weak self] message, active in
                self?.status = message
                self?.isCapturingSystemAudio = active
            }, complete: { [weak self] result in
                guard let self else { return }
                self.systemAudioCoordinator = nil
                self.isCapturingSystemAudio = false
                switch result {
                case .failure(let error):
                    try? capture.writeStatus("AUDIO_CAPTURE_FAILED\n" + error.localizedDescription + "\nAny original retained.", file: "media-status.txt")
                    self.busy = false
                    self.status = "Audio capture failed: " + error.localizedDescription
                    NSWorkspace.shared.open(capture.folder)
                case .success(let finished):
                    self.status = "Validating audio and processing locally…"
                    let session = ProcessingSession("Preparing system audio recording")
                    self.processing = session
                    Task.detached {
                        do {
                            let message = try finished.process(session: session)
                            await MainActor.run {
                                self.busy = false
                                self.status = message
                                NSWorkspace.shared.open(finished.folder)
                            }
                        } catch {
                            try? capture.writeStatus("AUDIO_PROCESSING_FAILED\n" + error.localizedDescription + "\nOriginal retained.", file: "media-status.txt")
                            await MainActor.run {
                                self.busy = false
                                self.status = "Audio processing failed; original retained. " + error.localizedDescription
                                NSWorkspace.shared.open(finished.folder)
                            }
                        }
                    }
                }
            })
            systemAudioCoordinator = coordinator
            coordinator.start()
        } catch {
            status = "Cannot prepare audio capture: " + error.localizedDescription
        }
    }

    func stopSystemAudioCapture() {
        if #available(macOS 14.2, *) {
            (systemAudioCoordinator as? SystemAudioCoordinator)?.stop()
        }
    }

    func captureStillImage() {
        guard !busy else { return }
        guard #available(macOS 15.0, *) else {
            status = "Screen Shot requires macOS 15 or later."
            return
        }
        guard let destination = preparedLibrary() else { return }
        busy = true
        status = "Choose Full Screen or Selected Region…"
        Task {
            defer { busy = false }
            do {
                if let saved = try await StillCapture.capture(destination: destination) {
                    let savedLabels = saved.formats.map(\.label).joined(separator: " + ")
                    status = "Screen shot saved in \(LibraryDestination.screenShotsName) (\(savedLabels))."
                    if saved.copyRequested {
                        status += saved.copiedToClipboard ? " Original copied to clipboard. Press ⌘V to paste." : " Clipboard copy failed."
                    } else {
                        status += " Clipboard unchanged."
                    }
                    if !saved.failures.isEmpty {
                        status += " Some outputs failed: " + saved.failures.joined(separator: " ")
                    }
                    // StillCapture has restored the main window. Open Finder only on request.
                    if let opened = saved.openDestinationIfRequested(using: { NSWorkspace.shared.open($0) }) {
                        status += opened ? " Destination folder opened." : " Could not open the destination folder."
                    }
                } else {
                    status = "Exited Screen Shot. Nothing saved or copied."
                }
            } catch {
                status = "Image capture failed: " + error.localizedDescription
            }
        }
    }

    func stopScreenCapture() {
        if #available(macOS 15.0, *) {
            (captureCoordinator as? CaptureCoordinator)?.stop()
        }
    }

    func download(onVideoReady: VideoReadyHandler? = nil) {
        guard !busy else { return }
        pendingCaptureFallbackURL = nil
        refreshWhisper()
        let link = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = URL(string: link),
              parsed.scheme == "https", parsed.user == nil, parsed.password == nil,
              let host = parsed.host?.lowercased() else {
            status = "Please enter a complete HTTPS video URL."
            return
        }

        guard let source = Self.detectedPlatform(for: host) else {
            status = "Unsupported URL source. You may use Screen Capture for authorized playback."
            offerScreenCaptureFallback(for: link)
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
        guard let destination = preparedLibrary() else { return }
        platform = source
        let authEnabled = UserDefaults.standard.bool(forKey: "browserAuthenticationEnabled")
        let authBrowser = UserDefaults.standard.string(forKey: "browserAuthenticationBrowser") ?? "chrome"
        let authProfile = UserDefaults.standard.string(forKey: "browserAuthenticationProfile") ?? "Default"
        busy = true
        status = "Downloading video and checking captions..."
        let session = ProcessingSession("Preparing authorized video download")
        processing = session

        Task.detached {
            do {
                let savedFolder = try Self.performDownload(
                    link: link,
                    platform: source,
                    destination: destination,
                    browserAuthentication: authEnabled ? (authBrowser, authProfile) : nil, session: session
                )

                await MainActor.run {
                    let report = (try? String(contentsOfFile: savedFolder + "/transcript-status.txt", encoding: .utf8)) ?? ""
                    if report.contains("TRANSCRIPT_CREATED_FROM_SOURCE_CAPTIONS") {
                        self.status = "Media saved. Transcript created from source captions."
                    } else if report.contains("TRANSCRIPT_CREATED_FROM_LOCAL_AUDIO") {
                        self.status = "Media saved. Transcript generated locally."
                    } else {
                        self.status = "Media saved; transcript not created. See transcript-status.txt or use Local Media — Generate Transcript Only."
                    }
                    self.busy = false
                    let saved = URL(fileURLWithPath: savedFolder, isDirectory: true)
                    if let onVideoReady {
                        onVideoReady(saved.appendingPathComponent("video.mp4"), destination, session)
                    } else { NSWorkspace.shared.open(saved) }
                }
            } catch {
                await MainActor.run {
                    let detail = error.localizedDescription
                    if let failure = error as? URLExtractionFailure, failure.permitsCaptureSuggestion {
                        self.status = "Direct download failed: " + String(detail.suffix(500))
                        self.offerScreenCaptureFallback(for: link)
                    } else if let failure = error as? URLExtractionFailure, !failure.permitsCaptureSuggestion {
                        self.status = "Direct download unavailable. Check authorized access or the reported local error: " + String(detail.suffix(500))
                    } else {
                        self.status = "Download or processing failed: " + String(detail.suffix(500))
                    }
                    self.busy = false
                }
            }
        }
    }

    nonisolated static func run(
        _ executable: String,
        _ arguments: [String],
        onLine: ((String) -> Void)? = nil
    ) throws -> String {
        try ProcessingCommand.checked(executable, arguments, onLine: onLine)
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
        guard path.lowercased().hasSuffix(".bin"), fm.fileExists(atPath: path, isDirectory: &directory),
              !directory.boolValue, fm.isReadableFile(atPath: path),
              let size = (try? fm.attributesOfItem(atPath: path)[.size]) as? NSNumber else { return false }
        return size.int64Value > 1_000_000
    }

    nonisolated static func localWhisperModel() -> String? {
        // Keep explicit selection and environment override, then choose the
        // strongest installed model appropriate to the computer's memory.
        if let selected = UserDefaults.standard.string(forKey: "whisperModelPath"), !selected.isEmpty {
            return validModel(selected) ? selected : nil
        }
        if let configured = ProcessInfo.processInfo.environment["HARTBEAT_WHISPER_MODEL"], validModel(configured) {
            return configured
        }
        return WhisperModelStore.autoModel()
    }

    nonisolated static func transcriptionReadiness() -> String {
        let fm = FileManager.default
        guard ["/opt/homebrew/bin/whisper-cli", "/usr/local/bin/whisper-cli"].contains(where: { fm.isExecutableFile(atPath: $0) }) else { return "Local Whisper: CLI missing" }
        guard ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"].contains(where: { fm.isExecutableFile(atPath: $0) }) else { return "Local Whisper: FFmpeg missing" }
        guard let model = localWhisperModel() else { return "Local Whisper: install or select a model" }
        return "Local Whisper: " + URL(fileURLWithPath: model).lastPathComponent + " detected (not yet tested)"
    }

    nonisolated static func localTranscription(
        audioPath: String, outputFolder: String, ffmpeg: String, session: ProcessingSession? = nil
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
                NSLocalizedDescriptionKey: "Whisper model missing. Open Settings > Whisper Transcription Model Manager to install or select a model."
            ])
        }
        // whisper.cpp expects 16 kHz, mono WAV; keep the user's original MP3.
        let scratch = fm.temporaryDirectory.appendingPathComponent("hartbeat-whisper-" + UUID().uuidString)
        try fm.createDirectory(at: scratch, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: scratch) }
        let wav = scratch.appendingPathComponent("audio.wav").path
        let prefix = scratch.appendingPathComponent("transcript").path
        try ProcessingCommand.ffmpeg(ffmpeg, ["-nostdin", "-y", "-i", audioPath,
                             "-ar", "16000", "-ac", "1", "-c:a", "pcm_s16le", wav],
                             stage: "Preparing audio for Whisper", session: session)
        let language = URL(fileURLWithPath: model).lastPathComponent.contains(".en") ? "en" : "auto"
        try ProcessingCommand.whisper(binary, ["-m", model, "-f", wav, "-l", language, "-otxt", "-of", prefix],
                                      wav: wav, ffmpeg: ffmpeg, session: session)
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
    nonisolated static func validatePlayable(_ path: String, ffmpeg: String, session: ProcessingSession? = nil) throws {
        try ProcessingCommand.ffmpeg(ffmpeg, ["-nostdin", "-v", "error", "-xerror",
                             "-i", path, "-f", "null", "-"], stage: "Validating playable media", session: session)
    }

    nonisolated static func performDownload(
        link: String,
        platform: String,
        destination: String,
        browserAuthentication: (browser: String, profile: String)? = nil, session: ProcessingSession? = nil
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
        _ = try LibraryDestination.prepare(path: destination)
        try CreatorLibraryStorage.directory(URL(fileURLWithPath: target, isDirectory: true))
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
        let output: String
        do {
            session?.begin("Downloading media · current stream")
            let progressArguments = session == nil ? ["--no-progress"] : ProcessingSignals.downloadArguments
            output = try run(videoTool, youtubeOptions + authenticationOptions + progressArguments + [
            "--no-playlist", "--ffmpeg-location", ffmpegDir,
            "--no-write-subs", "--no-write-auto-subs", "--write-info-json",
            // Prefer media already containing sound, then merge video+audio.
            "-f", "b[ext=mp4][acodec!=none]/bv*[ext=mp4]+ba[ext=m4a]/bv*+ba/best/bestaudio",
            "--merge-output-format", "mp4",
            "--print", "after_move:filepath", "-P", staging, "-o", template, link
            ], onLine: { line in if let session { ProcessingSignals.download(line, into: session) } })
        } catch {
            throw URLExtractionFailure(detail: error.localizedDescription)
        }
        session?.begin("Checking downloaded media")
        let candidates = output.components(separatedBy: .newlines)
            .filter { $0.hasPrefix(staging + "/") && fm.fileExists(atPath: $0) }
        guard candidates.count <= 1 else {
            throw NSError(domain: "HartBeatDownloader", code: 25, userInfo: [
                NSLocalizedDescriptionKey: "This link returned multiple videos. Paste a direct link to one post instead."
            ])
        }
        guard let videoPath = candidates.first else {
            throw URLExtractionFailure(detail: "Could not confirm downloaded video. " + String(output.suffix(400)))
        }
        let originalURL = URL(fileURLWithPath: videoPath)
        let originalName = originalURL.deletingPathExtension().lastPathComponent
        let titlePattern = #" \[[^\[\]/]+\]$"#
        let cleanTitle = originalName.replacingOccurrences(
            of: titlePattern, with: "", options: .regularExpression
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        let folderTitle = CreatorLibraryStorage.safeName(String(cleanTitle.prefix(85)), fallback: "Untitled Video")
        // Preserve the actual extractor ID as provenance, not a visible folder suffix.
        let sourceID = originalName.range(of: titlePattern, options: .regularExpression)
            .map { String(originalName[$0].dropFirst(2).dropLast()) }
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
        let outputDirectory = try LibraryDestination.createNumberedDirectory(
            in: URL(fileURLWithPath: target, isDirectory: true), base: folderTitle)
        let videoFolder = outputDirectory.path
        if let sourceID, !sourceID.isEmpty {
            try Data((sourceID + "\n").utf8).write(to: outputDirectory.appendingPathComponent("source-id.txt"),
                                                       options: .withoutOverwriting)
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
            try ProcessingCommand.ffmpeg(ffmpeg, args, stage: "Normalizing video", session: session)
            try requireStream(file: normalized, type: "video", ffprobe: ffprobe)
            try validatePlayable(normalized, ffmpeg: ffmpeg, session: session)
            // The exclusive new folder never replaces any prior harvest.
            try fm.moveItem(atPath: normalized, toPath: videoFile)
            if !hasAudio { mediaNote = "Silent video: no audio stream; no audio file generated." }
        } else {
            mediaNote = "Audio-only source: no MP4 generated."
        }
        if hasAudio {
            let preparedAudio = staging + "/.validated-audio.mp3"
            try ProcessingCommand.ffmpeg(ffmpeg, ["-nostdin", "-y", "-v", "error", "-xerror", "-i", videoPath,
                                 "-map", "0:a:0", "-vn", "-c:a", "libmp3lame", "-b:a", "192k",
                                 "-ar", "44100", preparedAudio], stage: "Extracting audio", session: session)
            try requireStream(file: preparedAudio, type: "audio", ffprobe: ffprobe)
            try validatePlayable(preparedAudio, ffmpeg: ffmpeg, session: session)
            try fm.moveItem(atPath: preparedAudio, toPath: audioFile)
        }
        try (link + "\n").write(
            toFile: videoFolder + "/source-url.txt", atomically: true, encoding: .utf8
        )
        try (mediaNote + "\n").write(
            toFile: videoFolder + "/media-status.txt", atomically: true, encoding: .utf8
        )

        // Read only the useful fields from the temporary extractor metadata.
        // Never copy the raw info JSON into the permanent library.
        let infoFile = originalURL.deletingPathExtension().appendingPathExtension("info.json")
        if let metadata = SourceMetadata.readExtractorFile(infoFile) {
            try metadata.writeSidecars(to: URL(fileURLWithPath: videoFolder, isDirectory: true))
        }

        // Attempt source captions before local speech recognition.
        var captionError = ""
        session?.begin("Checking source captions")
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
            let saved = videoFolder + "/captions" + (index == 0 ? "" : " (" + String(index + 1) + ")") + ".srt"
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
                    audioPath: audioFile, outputFolder: videoFolder, ffmpeg: ffmpeg, session: session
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
        session?.begin("Saving media and transcript status")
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

@MainActor
struct HartBeatLogo: View {
    var body: some View {
        Link(destination: URL(string: "https://hartbeatos.com")!) {
            if let imageURL = Bundle.main.url(forResource: "HartBeatOS-Header", withExtension: "png"),
               let image = NSImage(contentsOf: imageURL) {
                Image(nsImage: image).resizable().scaledToFit()
                    .padding(4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color(red: 0.13, green: 0.13, blue: 0.14)))
                    .accessibilityLabel("Visit HartBeatOS.com")
            } else {
                Text("HartBeat OS").font(.title2.bold())
            }
        }.help("Visit HartBeatOS.com")
    }
}

/// The original HartBeat OS multitool illustration is the invitation button.
/// The bundle build and installer verify the PNG.
@MainActor
struct KnowledgeMultitoolBadge: View {
    var body: some View {
        Group {
            if let imageURL = Bundle.main.url(forResource: "HartBeatOS-KnowledgeMultitool", withExtension: "png"),
               let image = NSImage(contentsOf: imageURL) {
                // The visible alpha bounds of the tilted bundled art are about
                // 12 pt right of its canvas center. Center the artwork, not the canvas.
                Image(nsImage: image).resizable().scaledToFit()
                    .frame(width: 80, height: 95)
                    .rotationEffect(.degrees(15))
                    .offset(x: -12)
            } else {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .resizable().scaledToFit().foregroundStyle(.red)
                    .frame(width: 80, height: 95)
                    .rotationEffect(.degrees(15))
            }
        }
        .accessibilityLabel("The Swiss Army Knife of Knowledge Harvesting")
        .help("The Swiss Army Knife of Knowledge Harvesting")
    }
}

enum HelpPage: String, Identifiable, Hashable {
    case about, instructions, installation, credits, dependencies, feedback, shareApp
    case visualHowItWorks, localTranscriptionHowItWorks, urlVideoHowItWorks
    case screenCaptureHowItWorks, systemAudioHowItWorks, screenshotHowItWorks
    var id: String { rawValue }
    var title: String {
        switch self {
        case .about: return "About HartBeat OS Knowledge Harvester"
        case .instructions: return "Instructions"
        case .installation: return "Setup & Installation"
        case .credits: return "Credits & Licenses"
        case .dependencies: return "Software & Dependencies"
        case .feedback: return "Share Feedback"
        case .shareApp: return "Share This FREE App"
        case .visualHowItWorks: return "How Intelligent Video Frame Harvester Works"
        case .localTranscriptionHowItWorks: return "How Local Media Transcription Works"
        case .urlVideoHowItWorks: return "How URL Video + Audio + Transcript Works"
        case .screenCaptureHowItWorks: return CaptureHelpKind.screenVideo.title
        case .systemAudioHowItWorks: return CaptureHelpKind.systemAudio.title
        case .screenshotHowItWorks: return CaptureHelpKind.screenshot.title
        }
    }
}

// Modeless, native information windows. One retained window per page, shared
// by all entry points; AppKit owns the dimensions and standard window controls.
@MainActor
final class InformationWindowPresenter: NSObject, ObservableObject, NSWindowDelegate {
    private var windows: [HelpPage: NSWindow] = [:]

    func show(_ page: HelpPage) {
        if let existing = windows[page] {
            if existing.isMiniaturized { existing.deminiaturize(nil) }
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let available = (NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 960, height: 740)
        let preferredWidth: CGFloat = page == .shareApp ? 560 : (page == .feedback ? 490 : (page == .instructions ? 800 : 760))
        let preferredHeight: CGFloat = page == .feedback ? 470 : (page == .shareApp ? 520 : 680)
        let width = min(preferredWidth, max(340, available.width - 48))
        let height = min(preferredHeight, max(240, available.height - 85))
        let information = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        information.title = page.title
        information.isReleasedWhenClosed = false
        information.isMovable = true
        information.tabbingMode = .disallowed
        information.delegate = self
        let hosting = NSHostingController(rootView: InformationPageView(
            page: page,
            onClose: { [weak self] in self?.close(page) },
            onOpen: { [weak self] nextPage in self?.show(nextPage) }
        ))
        hosting.sizingOptions = []
        information.contentViewController = hosting
        information.contentMinSize = NSSize(width: min(page == .feedback ? 360 : 480, width), height: min(page == .shareApp ? 360 : 320, height))
        information.setContentSize(NSSize(width: width, height: height))
        // Cascade slightly from the center, while keeping the whole frame onscreen.
        let frame = information.frame
        let offset = CGFloat(min(windows.count, 3)) * 16
        information.setFrameOrigin(NSPoint(
            x: max(available.minX, min(available.maxX - frame.width, available.midX - frame.width / 2 + offset)),
            y: max(available.minY, min(available.maxY - frame.height, available.midY - frame.height / 2 - offset))
        ))
        windows[page] = information
        information.makeKeyAndOrderFront(nil)
    }

    func close(_ page: HelpPage) {
        windows.removeValue(forKey: page)?.close()
    }

    func closeAll() {
        let opened = Array(windows.values)
        windows.removeAll()
        for information in opened { information.close() }
    }

    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow,
              let page = windows.first(where: { $0.value === closing })?.key else { return }
        windows.removeValue(forKey: page)
    }
}

@MainActor
struct BundledHelpView: View {
    let page: HelpPage
    let onClose: () -> Void

    private func read(_ name: String, _ ext: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext),
              let document = try? String(contentsOf: url, encoding: .utf8) else {
            return "Bundled document unavailable. Please reinstall the verified release."
        }
        return document
    }

    private var document: String {
        switch page {
        case .instructions: return read("USER_GUIDE", "md")
        case .installation: return read("INSTALL_MAC", "md")
        case .credits: return read("ThirdPartyNotices", "txt") + "\n\n──────── HartBeat OS source license ────────\n\n" + read("LICENSE", "txt")
        case .about, .dependencies, .feedback, .shareApp, .visualHowItWorks, .localTranscriptionHowItWorks, .urlVideoHowItWorks,
             .screenCaptureHowItWorks, .systemAudioHowItWorks, .screenshotHowItWorks: return ""
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(page.title).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { onClose() }.keyboardShortcut(.cancelAction).fixedSize()
            }
            Divider()
            ScrollViewReader { proxy in
                if page == .instructions {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 5)], spacing: 5) {
                        ForEach(GuideIllustration.allCases, id: \.rawValue) { illustration in
                            Button(illustration.title) { proxy.scrollTo(illustration.anchor, anchor: .top) }
                                .buttonStyle(.bordered).controlSize(.small)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 7) {
                        if page == .credits {
                            Text("Thank you to all the developers and open-source communities supporting this application.").font(.headline)
                            Text(document).font(.system(size: 12, design: .monospaced)).textSelection(.enabled)
                        } else {
                            let blocks = document.components(separatedBy: "```")
                            ForEach(blocks.indices, id: \.self) { index in
                                if index % 2 == 1 {
                                    let code = blocks[index].hasPrefix("bash\n") ? String(blocks[index].dropFirst(5)) : blocks[index]
                                    Text(code.trimmingCharacters(in: .newlines))
                                        .font(.system(size: 12, design: .monospaced)).textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(8).background(Color.secondary.opacity(0.1))
                                } else {
                                    let lines = blocks[index].components(separatedBy: "\n")
                                    ForEach(lines.indices, id: \.self) { i in
                                        let line = lines[i]
                                        if page == .instructions, let illustration = GuideIllustration.allCases.first(where: { $0.marker == line }) {
                                            IllustratedGuidePanel(illustration: illustration).id(illustration.anchor)
                                        } else if page == .installation && line == "<!-- test-media -->" {
                                            Button("Show Test Media in Finder") {
                                                if let folder = Bundle.main.resourceURL?.appendingPathComponent("Test Media", isDirectory: true) {
                                                    NSWorkspace.shared.activateFileViewerSelecting([folder.appendingPathComponent("Test.mp3")])
                                                }
                                            }
                                            .buttonStyle(.borderedProminent)
                                        } else if line.hasPrefix("### ") {
                                            Text(String(line.dropFirst(4))).font(.subheadline.bold()).padding(.top, 6)
                                        } else if line.hasPrefix("## ") {
                                            Text(String(line.dropFirst(3))).font(.headline).padding(.top, 8)
                                        } else if line.hasPrefix("# ") {
                                            Text(String(line.dropFirst(2))).font(.title3.bold())
                                        } else if line.isEmpty {
                                            Color.clear.frame(height: 2)
                                        } else if let styled = try? AttributedString(markdown: line, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
                                            Text(styled).font(.system(size: 13)).textSelection(.enabled)
                                        } else {
                                            Text(line).font(.system(size: 13)).textSelection(.enabled)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 4)
                    .padding(.trailing, 28)
                    .padding(.vertical, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

@MainActor
struct InformationPageView: View {
    let page: HelpPage
    let onClose: () -> Void
    let onOpen: (HelpPage) -> Void

    var body: some View {
        switch page {
        case .about: AboutDownloaderView(onClose: onClose, onOpen: onOpen)
        case .dependencies: DependenciesView(onClose: onClose)
        case .feedback: FeedbackChooserView(onClose: onClose)
        case .shareApp: ShareInvitationView(onClose: onClose)
        case .visualHowItWorks: VisualExtractionHelpView(onClose: onClose)
        case .localTranscriptionHowItWorks: LocalTranscriptionHelpView(onClose: onClose)
        case .urlVideoHowItWorks: URLVideoHelpView(onClose: onClose)
        case .screenCaptureHowItWorks: CaptureActionHelpView(kind: .screenVideo, onClose: onClose)
        case .systemAudioHowItWorks: CaptureActionHelpView(kind: .systemAudio, onClose: onClose)
        case .screenshotHowItWorks: CaptureActionHelpView(kind: .screenshot, onClose: onClose)
        case .instructions, .installation, .credits:
            BundledHelpView(page: page, onClose: onClose)
        }
    }
}

@MainActor
struct AboutDownloaderView: View {
    let onClose: () -> Void
    let onOpen: (HelpPage) -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("About HartBeat OS Knowledge Harvester").font(.headline)
            HarvesterBrandHeader(onClose: onClose)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("FREE knowledge capture and local speech transcription.")
                        .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    Text("Current release: Apple Silicon macOS.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    HarvesterBrandStatement(compact: true)
                    Text(HarvesterBrand.description).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                    Text(HarvesterBrand.philosophy).font(.headline).foregroundStyle(HarvesterBrand.accent(scheme))
                        .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                    HartBeatMissionExample(compact: true)
                    HartBeatArchitectAttribution(compact: true)
                    HartBeatWebsitePaths(compact: true)
                    Divider()
                    Button { onOpen(.feedback) } label: {
                        Label("Share Feedback", systemImage: "text.bubble")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.bordered)
                    Button { onOpen(.shareApp) } label: {
                        Label("Share This FREE App", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(.bordered)
                    ReleaseUpdateView()
                    Text("Copyright © 2026 UpperStatus, Inc.").font(.caption)
                    Text("Application source code: MIT. The original HartBeat-OS copyright and license are preserved. HartBeat OS names and logo artwork are separately owned. Third-party technologies retain their own licenses.")
                        .font(.caption).fixedSize(horizontal: false, vertical: true)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 7) {
                        ForEach([HelpPage.instructions, .installation, .dependencies, .credits]) { page in
                            Button { onOpen(page) } label: {
                                Text(page.title).frame(maxWidth: .infinity)
                            }.buttonStyle(.bordered)
                        }
                    }
                    Text("Use only authorized media. Verify machine-generated transcripts. All features remain free.")
                        .font(.caption).foregroundStyle(.secondary)
                    Link("Discover Ehsan.ART", destination: URL(string: "https://ehsan.art")!).font(.caption)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4)
                .padding(.trailing, 28)
                .padding(.vertical, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

@MainActor
struct DownloaderSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var appearance: DownloaderAppearance
    @ObservedObject var model: VideoModel
    @ObservedObject var whisperManager: WhisperManagerState
    let onOpenHelp: (HelpPage) -> Void
    let onOpenWhisper: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text("Settings").font(.title2.bold()); Spacer(); Button("Close") { dismiss() }.disabled(whisperManager.running) }
            Picker("Appearance", selection: $appearance.choice) {
                Text("System").tag("System")
                Text("Light").tag("Light")
                Text("Dark").tag("Dark")
            }.pickerStyle(.segmented)
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Label("Local Whisper", systemImage: "waveform").font(.headline)
                HStack(alignment: .center) {
                    Text(model.whisperReadiness).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Button("Refresh") { model.refreshWhisper() }.disabled(whisperManager.running || model.busy)
                }
                Button {
                    onOpenWhisper()
                } label: {
                    Label("Whisper Transcription Model Manager", systemImage: "list.bullet.rectangle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.disabled(model.busy || whisperManager.running)
            }
            Divider()
            Button("Software & Dependencies") { onOpenHelp(.dependencies) }.disabled(whisperManager.running)
            Button("Setup & Installation") { onOpenHelp(.installation) }.disabled(whisperManager.running)
        }.padding(20).frame(width: 410)
        .interactiveDismissDisabled(whisperManager.running)
    }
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
        let swiftStatus = "Source builds only; not checked"
        let detectedModel = VideoModel.localWhisperModel()
        entries = [
            DependencyInfo(id: "Homebrew", description: "Optional package manager; detected path", installed: binary("brew") ?? "Missing", required: false),
            DependencyInfo(id: "Swift", description: "Xcode Command Line Tools; source builds only", installed: swiftStatus, required: false),
            DependencyInfo(id: "yt-dlp", description: "Supported URL downloads and captions", installed: status("yt-dlp"), required: false),
            DependencyInfo(id: "FFmpeg", description: "Media conversion and transcription audio preparation", installed: status("ffmpeg", ["-version"]), required: false),
            DependencyInfo(id: "FFprobe", description: "Media validation; provided by FFmpeg", installed: status("ffprobe", ["-version"]), required: false),
            DependencyInfo(id: "Deno", description: "YouTube downloads; EJS may use npm", installed: status("deno"), required: false),
            DependencyInfo(id: "whisper-cli", description: "Local transcription engine (path only; not tested)", installed: binary("whisper-cli") ?? "Missing", required: false),
            DependencyInfo(id: "Whisper model", description: "Local transcription model (detected, not tested)", installed: detectedModel.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Not configured", required: false)
        ]
        checkedAt = "Checked just now"
    }
}

@MainActor
struct DependenciesView: View {
    let onClose: () -> Void
    @StateObject private var inspector = DependencyInspector()
    @AppStorage("browserAuthenticationEnabled") private var browserAuthenticationEnabled = false
    @AppStorage("browserAuthenticationBrowser") private var browserAuthenticationBrowser = "chrome"
    @AppStorage("browserAuthenticationProfile") private var browserAuthenticationProfile = "Default"
    private let install = "brew install yt-dlp ffmpeg deno whisper-cpp"
    private let update = "brew update && brew upgrade yt-dlp ffmpeg deno whisper-cpp"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Software & Dependencies").font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Refresh") { inspector.refresh() }.fixedSize()
                Button("Close") { onClose() }.keyboardShortcut(.cancelAction).fixedSize()
            }
            Divider()
            GeometryReader { viewport in
                let stacked = viewport.size.width < 590
                let layout = stacked
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Requirements vary by action. Screenshots need no external command-line tools. Detected tools and models are not guaranteed to work. The app never installs or upgrades them silently.")
                            .font(.caption).foregroundStyle(.secondary)
                        ForEach(inspector.entries) { item in
                            layout {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.id).font(.headline)
                                    Text(item.description).font(.caption).foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Text(item.installed)
                                    .font(.caption.monospaced())
                                    .fixedSize(horizontal: false, vertical: true)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: stacked ? .infinity : 220, alignment: stacked ? .leading : .trailing)
                                    .foregroundStyle(item.installed == "Missing" && item.required ? Color.red : Color.secondary)
                            }
                            Divider()
                        }
                        Text("Browser Authentication (optional)").font(.headline)
                        Toggle("Use my signed-in browser session for downloads", isOn: $browserAuthenticationEnabled)
                        layout {
                            Picker("Browser", selection: $browserAuthenticationBrowser) {
                                Text("Chrome").tag("chrome")
                                Text("Safari").tag("safari")
                                Text("Firefox").tag("firefox")
                                Text("Brave").tag("brave")
                                Text("Edge").tag("edge")
                            }.frame(maxWidth: stacked ? .infinity : 230)
                            if browserAuthenticationBrowser != "safari" {
                                TextField("Profile (e.g. Profile 3)", text: $browserAuthenticationProfile)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }.disabled(!browserAuthenticationEnabled)
                        Text("Off by default. Browser cookies contain sensitive login sessions. yt-dlp reads them locally with your permission; macOS may request Keychain access. HartBeat OS does not export or store cookies. HartBeat OS Knowledge Harvester may need additional macOS permissions for some browsers. Use only for content your account is permitted to access.")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Text("An installed version is not a guarantee of platform compatibility. Check GitHub Issues if a site changes.")
                            .font(.caption).foregroundStyle(.secondary)
                        layout {
                            Button("Copy Install Command") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(install, forType: .string) }
                            Button("Copy Update Command") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(update, forType: .string) }
                        }
                        Link("Install Homebrew from brew.sh", destination: URL(string: "https://brew.sh")!)
                        Text("Review commands in Terminal first. Omit packages you do not use; upgrade only packages already installed. Whisper requires a compatible local model.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 4)
                    .padding(.trailing, 28)
                    .padding(.vertical, 4)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

enum MainPanel: String, Identifiable {
    case settings
    var id: String { rawValue }
}

@MainActor
final class CompactPresentation: ObservableObject {
    @Published var selected: KnowledgeAction
    @Published var setupExpanded: Bool
    @Published var destinationExpanded = false
    @Published var menuExpanded = false
    @Published var donationExpanded = false
    @Published var visualExpanded = false
    @Published var batchMode = false
    @Published var panel: MainPanel?
    var pendingInformationPage: HelpPage?
    @Published var pendingWhisperWindow = false
    @Published var measuredHeight: CGFloat = 420

    init() {
        let choice = KnowledgeAction.restored()
        selected = choice
        setupExpanded = choice.showsDirectDownloadSetup
        visualExpanded = choice == .localVisual
    }

    // Selection is deliberately separate from execution.
    func choose(_ action: KnowledgeAction) {
        selected = action
        action.remember()
        setupExpanded = action.showsDirectDownloadSetup
        visualExpanded = action == .localVisual
        menuExpanded = false
    }
}

private struct CompactHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

@MainActor
struct ContentView: View {
    @StateObject private var model = VideoModel()
    @StateObject private var presentation = CompactPresentation()
    @StateObject private var invitationWindow = InvitationWindowPresenter()
    @StateObject private var informationWindows = InformationWindowPresenter()
    @StateObject private var appearance = DownloaderAppearance()
    @StateObject private var whisperManager = WhisperManagerState()
    @StateObject private var whisperWindow = WhisperModelWindowPresenter()
    @StateObject private var creatorLibrary = CreatorLibraryModel()
    @StateObject private var visualKnowledge = VisualKnowledgeModel()
    @AppStorage(KnowledgeAction.automaticVisualKey) private var autoVisual = false
    private var showsVisualExtraction: Bool {
        presentation.batchMode ? creatorLibrary.format == .video && creatorLibrary.platform.supported : activeAction.showsVisualExtraction
    }
    private func automaticHandler() -> VideoReadyHandler? {
        guard autoVisual else { return nil }
        let options = VisualOptions.saved()
        let openDestination = VisualCompletionPolicy.openDestinationEnabled()
        let visual = visualKnowledge
        let display = presentation
        return { video, destination, session in
            display.visualExpanded = true
            visual.startAutomatic(video: video, destination: destination, options: options, openDestination: openDestination, session: session)
        }
    }
    private var appBusy: Bool { model.busy || creatorLibrary.busy || creatorLibrary.paused || visualKnowledge.busy || whisperWindow.isPresented }
    private var processingSession: ProcessingSession? {
        model.processing ?? creatorLibrary.processing ?? visualKnowledge.processing
    }
    private let platforms = ["Screen Capture", "YouTube", "Facebook", "Instagram", "X", "TikTok", "LinkedIn", "Reddit", "Substack"]

    private var activeAction: KnowledgeAction {
        if model.isCapturing { return .video }
        if model.isCapturingSystemAudio { return .audio }
        return presentation.selected
    }

    private var validDownloadURL: Bool {
        guard let url = URL(string: model.url.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme?.lowercased() == "https", let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil else { return false }
        return true
    }

    private var activeDisabled: Bool {
        if model.isCapturing || model.isCapturingSystemAudio { return false }
        return appBusy || (activeAction == .download && !validDownloadURL)
    }

    private func label(_ action: KnowledgeAction, recording: Bool = false) -> String {
        switch action {
        case .download: return "URL Video + Audio + Transcript"
        case .video: return recording ? "Stop Screen Capture" : "Screen Capture + Audio + Transcript"
        case .local: return "Local Media — Generate Transcript Only"
        case .audio: return recording ? "Stop System Audio Capture" : "Podcast/Radio/System Audio Capture + Transcript"
        case .screenshot: return "Screen Shot"
        case .localVisual: return "Local Video — Intelligent Frame Harvester"
        }
    }

    private func style(_ action: KnowledgeAction) -> PersistentActionButtonStyle {
        switch action {
        case .download: return .init(red: 0.70, green: 0.90, blue: 0.20, darkInk: true, hoverColor: Color(red: 0.36, green: 0.62, blue: 0.04))
        case .video: return .init(red: 0.86, green: 0.15, blue: 0.20, darkInk: false)
        case .local: return .init(red: 0.00, green: 0.40, blue: 0.84, darkInk: false)
        case .audio: return .init(red: 1.0, green: 0.68, blue: 0.20, darkInk: true, hoverColor: Color(red: 0.88, green: 0.40, blue: 0.04))
        case .screenshot: return .init(red: 1.0, green: 0.40, blue: 0.70, darkInk: true)
        case .localVisual: return .init(red: 0.49, green: 0.22, blue: 0.65, darkInk: false)
        }
    }

    @ViewBuilder private func icon(_ action: KnowledgeAction, recording: Bool) -> some View {
        if recording {
            Image(systemName: "stop.circle.fill")
        } else {
            switch action {
            case .download: Image(systemName: "arrow.down.circle")
            case .video: Image(systemName: "record.circle")
            case .local: Image(systemName: "doc.text")
            case .audio: ReelToReelIcon().stroke(lineWidth: 1.15).frame(width: 21, height: 15)
            case .screenshot: Image(systemName: "camera")
            case .localVisual: Image(systemName: "photo.on.rectangle.angled")
            }
        }
    }

    private func collapseForRecording() {
        presentation.menuExpanded = false
        presentation.setupExpanded = false
        presentation.destinationExpanded = false
        presentation.donationExpanded = false
        presentation.visualExpanded = false
    }

    private func closeAuxiliaryWindows() {
        invitationWindow.close()
        informationWindows.closeAll()
    }

    private func openInformation(_ page: HelpPage) {
        guard !appBusy else { return }
        invitationWindow.close()
        informationWindows.show(page)
    }

    private func executeSelected() {
        // A live recording always exposes and invokes its own stop action,
        // regardless of the user's stored selection.
        if model.isCapturing { model.stopScreenCapture(); return }
        if model.isCapturingSystemAudio { model.stopSystemAudioCapture(); return }
        guard !appBusy else { return }
        closeAuxiliaryWindows()
        presentation.menuExpanded = false
        switch presentation.selected {
        case .download: if validDownloadURL { model.download(onVideoReady: automaticHandler()) }
        case .video: model.beginScreenCapture(onVideoReady: automaticHandler())
        case .local: model.transcriptOnly()
        case .audio: model.beginSystemAudioCapture()
        case .screenshot: model.captureStillImage()
        case .localVisual: presentation.visualExpanded = true; visualKnowledge.choose()
        }
    }

    private func platformName(_ item: String) -> String {
        switch item {
        case "Screen Capture": return "Select platform"
        case "X": return "X (Twitter)"
        case "Substack": return "Substack (experimental)"
        default: return item
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 4) {
            VStack(spacing: 8) {
                FeedbackInvitationButton { openInformation(.feedback) }.disabled(appBusy)
                HartBeatLogo().frame(width: 220, height: 81)
                    .buttonStyle(.plain)
                    .modifier(InvitationHotSurface())
            }
            .frame(width: 220)
            Spacer(minLength: 4)
            Button { invitationWindow.show() } label: {
                KnowledgeMultitoolBadge()
                    .frame(width: 80, height: 104)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .modifier(InvitationHotSurface())
            .help("Your Invitation to Build a Better AI Future")
            .accessibilityLabel("Open the HartBeat OS invitation")
            .disabled(appBusy)
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 4) {
                Button { openInformation(.shareApp) } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 24, weight: .medium))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .modifier(InvitationHotSurface())
                .help("Share This FREE App")
                .accessibilityLabel("Share This FREE App")
                .disabled(appBusy)
                .padding(.bottom, 8)
                Link(destination: HarvesterBrand.githubRepository) {
                    Text("HartBeat OS\nKnowledge Harvester")
                        .font(.title3.bold())
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.trailing)
                        .padding(.horizontal, 3)
                        .padding(.vertical, 2)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .modifier(InvitationHotSurface())
                .help("Visit the Knowledge Harvester public GitHub repository")
                .accessibilityLabel("HartBeat OS Knowledge Harvester")
                .accessibilityHint("Opens the public GitHub repository in your browser.")
                Text(hartBeatVideoVersion).font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    Toggle("Batch Mode", isOn: $presentation.batchMode).toggleStyle(.checkbox)
                        .fixedSize(horizontal: true, vertical: false)
                        .help("Switch between single-item tools and Creator Library batch processing.")
                    Button { presentation.panel = .settings } label: { Label("Settings", systemImage: "gearshape") }
                        .buttonStyle(UtilityHoverButtonStyle())
                }.disabled(appBusy)
            }.layoutPriority(1)
        }
    }

    private var automaticVisualToggle: some View {
        Toggle("Automatically Run Step 3 after video is harvested", isOn: $autoVisual)
            .help("Harvest frames using saved Step 3 settings after a successful download or recording.")
            .padding(.top, 5)
            .disabled(appBusy)
    }

    private var downloadSetup: some View {
        PanelDisclosure(number: 2, tint: .green, isExpanded: $presentation.setupExpanded) {
            HStack(alignment: .bottom, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Source").font(.caption).foregroundStyle(.secondary)
                    Menu {
                        Picker("Direct-download source", selection: $model.platform) {
                            ForEach(platforms, id: \.self) { item in Text(platformName(item)).tag(item) }
                        }.pickerStyle(.inline)
                    } label: {
                        UtilityHoverMenuLabel(title: platformName(model.platform))
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .frame(width: 146)
                    .accessibilityLabel("Direct-download source")
                    .accessibilityValue(platformName(model.platform))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Video URL").font(.caption).foregroundStyle(.secondary)
                    HStack {
                        TextField("https://...", text: $model.url).textFieldStyle(.roundedBorder)
                        Button(model.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Paste" : "Clear") { model.pasteOrClearURL() }
                            .buttonStyle(UtilityHoverButtonStyle())
                    }
                }
            }.padding(.top, 6)
            automaticVisualToggle
        } label: {
            HStack {
                Label("Direct download setup", systemImage: "arrow.down.circle").font(.headline)
                Spacer()
                Text(platformName(model.platform) + (validDownloadURL ? " · URL ready" : " · URL")).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .disabled(appBusy)
    }

    private var destination: some View {
        PanelDisclosure(number: 1, tint: .blue, isExpanded: $presentation.destinationExpanded) {
            HStack {
                Image(systemName: "folder")
                VStack(alignment: .leading, spacing: 3) {
                    Text("Selected parent").font(.caption.bold())
                    Text(model.masterFolder).lineLimit(2).font(.caption).textSelection(.enabled)
                }
                Spacer()
                Button("Choose…") { model.chooseFolder() }
                    .buttonStyle(UtilityHoverButtonStyle())
            }.padding(.top, 6)
            VStack(alignment: .leading, spacing: 3) {
                Text("Knowledge Library (fixed name)").font(.caption.bold())
                Text(LibraryDestination.name).font(.caption).textSelection(.enabled)
                Text("All new output is saved inside this library. Parent folder is remembered.").font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            HStack {
                Label("Destination Parent Folder", systemImage: "folder").font(.headline)
                Spacer()
                Text(URL(fileURLWithPath: model.masterFolder).lastPathComponent).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .disabled(appBusy)
    }

    private var captureHelpPage: HelpPage? {
        switch activeAction {
        case .video: return .screenCaptureHowItWorks
        case .audio: return .systemAudioHowItWorks
        case .screenshot: return .screenshotHowItWorks
        case .localVisual: return .visualHowItWorks
        default: return nil
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(activeAction.selectedActionCaption).font(.caption.weight(.semibold)).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text("Last choice remembered").font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: true, vertical: false)
            }
            HStack(spacing: 6) {
                Button { executeSelected() } label: {
                    HStack(spacing: 7) {
                        icon(activeAction, recording: model.isCapturing || model.isCapturingSystemAudio)
                        Text(label(activeAction, recording: model.isCapturing || model.isCapturingSystemAudio))
                            .multilineTextAlignment(.center)
                    }.frame(maxWidth: .infinity)
                }.buttonStyle(style(activeAction)).disabled(activeDisabled)
                Button {
                    presentation.menuExpanded.toggle()
                } label: {
                    Label(presentation.menuExpanded ? "Close" : "Change", systemImage: presentation.menuExpanded ? "chevron.up" : "chevron.down")
                }.buttonStyle(UtilityHoverButtonStyle())
                    .disabled(appBusy)
                    .help("Choose a different action; choosing does not start it.")
            }
            if activeAction == .download {
                HStack {
                    Spacer()
                    Button { openInformation(.urlVideoHowItWorks) } label: {
                        Label("How It Works", systemImage: "info.circle").font(.caption)
                    }.buttonStyle(.link)
                    .help("Learn how URL video, audio and transcript harvesting works")
                    .disabled(appBusy)
                }
            }
            if activeAction == .local {
                HStack {
                    Spacer()
                    Button { openInformation(.localTranscriptionHowItWorks) } label: {
                        Label("How It Works", systemImage: "info.circle").font(.caption)
                    }.buttonStyle(.link)
                    .help("Learn how local audio and video transcription works")
                    .disabled(appBusy)
                }
            }
            if let page = captureHelpPage {
                HStack {
                    Spacer()
                    Button { openInformation(page) } label: {
                        Label("How It Works", systemImage: "info.circle").font(.caption)
                    }.buttonStyle(.link)
                    .help(page.title)
                    .disabled(appBusy)
                }
            }
            if activeAction.showsInlineAutomaticVisualOption {
                automaticVisualToggle
            }
            if presentation.menuExpanded && !appBusy {
                VStack(spacing: 5) {
                    ForEach(KnowledgeAction.allCases) { action in
                        Button {
                            presentation.choose(action)
                        } label: {
                            HStack(spacing: 8) {
                                icon(action, recording: false)
                                Text(label(action)).multilineTextAlignment(.leading)
                                Spacer()
                                if presentation.selected == action { Image(systemName: "checkmark") }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(style(action))
                            .accessibilityValue(presentation.selected == action ? "Selected" : "Not selected")
                    }
                }.padding(7)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.3), lineWidth: 1))
            }
            if activeAction == .download && !validDownloadURL && !appBusy {
                Text("Paste a complete HTTPS video URL to enable downloading.").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var donation: some View {
        PanelDisclosure(tint: .orange, isExpanded: $presentation.donationExpanded) {
            VStack(spacing: 6) {
                Text("If our HartBeat OS Knowledge Harvester makes your life better, help us make the world a little better.")
                    .font(.caption).multilineTextAlignment(.center)
                Text("Support Ehsan.ART’s Unity & Peace (UP World) Project.").font(.caption.bold())
                HStack {
                    ForEach(["$1", "$5", "$20", "Other"], id: \.self) { amount in
                        Text(amount).font(.caption.bold()).frame(maxWidth: .infinity)
                            .padding(6)
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.secondary.opacity(0.5)))
                    }
                }.foregroundStyle(.secondary)
                Text("Suggested contributions. Payment options are not configured yet.").font(.caption2).foregroundStyle(.secondary)
                Link("Discover Ehsan.ART", destination: URL(string: "https://ehsan.art")!).font(.caption.bold())
                Text("Contributions are voluntary. All features remain free.").font(.caption2).foregroundStyle(.secondary)
            }.padding(.top, 8)
        } label: {
            HStack {
                Group {
                    if let url = Bundle.main.url(forResource: "HartBeatOS-KnowledgeHarvester", withExtension: "icns"),
                       let image = NSImage(contentsOf: url) {
                        Image(nsImage: image).resizable().scaledToFit()
                    } else {
                        Image(systemName: "heart.fill").resizable().scaledToFit().foregroundStyle(.red)
                    }
                }.frame(width: 24, height: 24).accessibilityHidden(true)
                Text("Love this FREE App?").font(.headline)
                Text("Pay it forward.").font(.caption)
                Spacer(minLength: 0)
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 9) {
            header
            destination
            if presentation.batchMode {
                CreatorLibraryView(batch: creatorLibrary, destination: model.folder, autoVisual: $autoVisual)
                    .disabled(visualKnowledge.busy || model.busy)
            } else {
                if activeAction.showsDirectDownloadSetup {
                    downloadSetup
                }
                actions
            }
            if showsVisualExtraction || visualKnowledge.busy {
                VisualKnowledgeView(model: visualKnowledge, destination: model.folder, otherBusy: model.busy || creatorLibrary.busy || creatorLibrary.paused, expanded: $presentation.visualExpanded, showHowItWorks: presentation.batchMode || activeAction != .localVisual, onHowItWorks: { openInformation(.visualHowItWorks) })
            }
            if !presentation.batchMode { HStack(alignment: .top, spacing: 6) {
                if model.busy && model.processing == nil { ProgressView().controlSize(.small) }
                Text(model.status).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            } }
            donation
            Divider()
            HStack {
                Spacer()
                Button("Instructions") { openInformation(.instructions) }
                    .buttonStyle(UtilityHoverButtonStyle())
                Button("About") { openInformation(.about) }
                    .buttonStyle(UtilityHoverButtonStyle())
            }.font(.caption).disabled(appBusy)
        }.padding(15)
        .disabled(whisperWindow.isPresented || presentation.pendingWhisperWindow)
    }

    var body: some View {
        ScrollView {
            content.background(GeometryReader { proxy in
                Color.clear.preference(key: CompactHeightKey.self, value: proxy.size.height)
            })
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let session = processingSession {
                ProcessingProgressView(session: session)
                    .padding(.horizontal, 15).padding(.vertical, 6)
                    .background(.regularMaterial)
            }
        }
        .frame(width: 560, height: min(max(240, presentation.measuredHeight + (processingSession == nil ? 0 : 128)), max(240, min(650, (NSScreen.main?.visibleFrame.height ?? 740) - 90))))
        .onPreferenceChange(CompactHeightKey.self) { height in
            Task { @MainActor in
                if abs(presentation.measuredHeight - height) > 1 { presentation.measuredHeight = height }
            }
        }
        // Modeless information windows must never get in the way of capture
        // or other busy workflows. Close them before presenting a modal panel.
        .onReceive(model.$busy) { if $0 { closeAuxiliaryWindows() } }
        .onReceive(creatorLibrary.$busy) { if $0 { closeAuxiliaryWindows() } }
        .onReceive(creatorLibrary.$paused) { if $0 { closeAuxiliaryWindows() } }
        .onReceive(visualKnowledge.$busy) { if $0 { closeAuxiliaryWindows() } }
        .onReceive(presentation.$panel) { if $0 != nil { closeAuxiliaryWindows() } }
        .onDisappear { closeAuxiliaryWindows() }
        .onReceive(model.$isCapturing) { active in
            if active { collapseForRecording() }
        }
        .onReceive(model.$isCapturingSystemAudio) { active in
            if active { collapseForRecording() }
        }
        .alert("Unable to download video directly", isPresented: $model.showCaptureFallback) {
            Button("Switch to Screen Capture") {
                closeAuxiliaryWindows()
                let failedURL = model.takeCaptureFallbackURL()
                presentation.choose(.video)
                DispatchQueue.main.async { model.beginScreenCapture(sourceURL: failedURL, onVideoReady: automaticHandler()) }
            }
            Button("Cancel", role: .cancel) { _ = model.takeCaptureFallbackURL() }
        } message: {
            Text("The download engine could not process this URL. If you are authorized to record the video, continue using Screen Capture.")
        }
        .sheet(item: $presentation.panel, onDismiss: {
            // Open the independent document only after Settings' modal sheet
            // has dismissed so it cannot steal focus from the new window.
            if presentation.pendingWhisperWindow {
                presentation.pendingWhisperWindow = false
                guard !appBusy else { return }
                let owner = presentation
                whisperWindow.show(model: model, manager: whisperManager, onClosed: {
                    // Native close and successful verification both restore Settings.
                    owner.panel = .settings
                })
            } else if let page = presentation.pendingInformationPage {
                presentation.pendingInformationPage = nil
                openInformation(page)
            }
        }) { panel in
            switch panel {
            case .settings:
                DownloaderSettingsView(appearance: appearance, model: model, whisperManager: whisperManager,
                    onOpenHelp: { page in
                        presentation.pendingInformationPage = page
                        presentation.panel = nil
                    }, onOpenWhisper: {
                        presentation.pendingWhisperWindow = true
                        presentation.panel = nil
                    })
            }
        }
        .onReceive(model.$showWhisperSettings) { requested in
            if requested {
                // Published emits before storage changes; defer clearing to the main actor.
                Task { @MainActor in
                    presentation.panel = .settings
                    model.showWhisperSettings = false
                }
            }
        }
        .onReceive(model.$masterFolder.dropFirst()) { _ in creatorLibrary.invalidate() }
        .onAppear {
            appearance.apply()
            model.refreshWhisperOnLaunch()
            // Missing models are explained in the status and opened only when
            // requested; restoring the action must never run an action.
        }
    }
}

// Keep the complete visible header (including its padding and empty space) a native button.
struct PanelDisclosure<Content: View, Header: View>: View {
    var number: Int? = nil
    let tint: Color
    @Binding var isExpanded: Bool
    let content: () -> Content
    let label: () -> Header

    init(number: Int? = nil, tint: Color, isExpanded: Binding<Bool>,
         @ViewBuilder content: @escaping () -> Content,
         @ViewBuilder label: @escaping () -> Header) {
        self.number = number
        self.tint = tint
        self._isExpanded = isExpanded
        self.content = content
        self.label = label
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: 7) {
                    if let number {
                        Text(String(number)).font(.headline.monospacedDigit())
                            .frame(minWidth: 14, alignment: .center)
                    }
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption.bold())
                        .frame(width: 10)
                        .accessibilityHidden(true)
                    label().frame(maxWidth: .infinity, alignment: .leading)
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PanelHeaderStyle(tint: tint))
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint(isExpanded ? "Collapse section" : "Expand section")
            if isExpanded {
                VStack(alignment: .leading, spacing: 5, content: content)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
            }
        }
        .background(RoundedRectangle(cornerRadius: 8).fill(tint.opacity(0.07)))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(tint.opacity(0.65), lineWidth: 1).allowsHitTesting(false))
    }
}

@MainActor
private struct PanelHeaderStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        ColoredButtonHoverSurface { hot in
            configuration.label
                .background(tint.opacity(isEnabled ? (configuration.isPressed ? (hot ? 0.46 : 0.36) : (hot ? 0.36 : 0.21)) : 0.08))
                .opacity(isEnabled ? 1 : 0.68)
        }
    }
}

// Custom fills are intentionally independent of key-window status. Preserve
// normal Button actions, accessibility, and the caller's disabled conditions.
@MainActor
private struct PersistentActionButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    let fill: Color
    let hoverFill: Color
    let ink: Color

    init(red: Double, green: Double, blue: Double, darkInk: Bool, hoverColor: Color? = nil) {
        fill = Color(red: red, green: green, blue: blue)
        ink = darkInk ? .black : .white
        // Default: lighten black-ink buttons and deepen white-ink buttons.
        // The very bright lime and amber actions have explicit deeper hover
        // shades for a more visible change while retaining readable black ink.
        let adjust: (Double) -> Double = { darkInk ? $0 + (1 - $0) * 0.26 : $0 * 0.80 }
        hoverFill = hoverColor ?? Color(red: adjust(red), green: adjust(green), blue: adjust(blue))
    }

    func makeBody(configuration: Configuration) -> some View {
        ColoredButtonHoverSurface { hot in
            configuration.label
                .font(.system(size: 13))
                .foregroundStyle(isEnabled ? ink : Color.primary.opacity(0.85))
                .padding(.vertical, 5)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 25)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill((hot ? hoverFill : fill).opacity(isEnabled ? (configuration.isPressed ? 0.78 : 1.0) : 0.38))
                )
                .contentShape(RoundedRectangle(cornerRadius: 6))
        }
    }
}

// Two exposed tape reels, center hubs and a tape path (not a cassette).
private struct ReelToReelIcon: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.size.width / 21, sy = rect.size.height / 15
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.origin.x + x*sx, y: rect.origin.y + y*sy) }
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: rect.origin.x + x*sx, y: rect.origin.y + y*sy, width: w*sx, height: h*sy)
        }
        var p = Path()
        for x in [CGFloat(5.5), CGFloat(15.5)] {
            p.addEllipse(in: box(x-4.5, 0.5, 9, 9))
            p.addEllipse(in: box(x-1.0, 4.0, 2, 2))
            p.move(to: point(x, 3.8)); p.addLine(to: point(x, 1.3))
            p.move(to: point(x-1.0, 5.5)); p.addLine(to: point(x-3.2, 7.2))
            p.move(to: point(x+1.0, 5.5)); p.addLine(to: point(x+3.2, 7.2))
        }
        p.move(to: point(2, 8)); p.addLine(to: point(4, 12))
        p.addLine(to: point(17, 12)); p.addLine(to: point(19, 8))
        p.move(to: point(1, 14)); p.addLine(to: point(20, 14))
        return p
    }
}

@main
@MainActor
struct HartBeatVideoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}
