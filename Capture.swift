import AppKit
import AVFoundation
import CoreGraphics
import Darwin
import ScreenCaptureKit

struct URLExtractionFailure: LocalizedError {
    let detail: String
    var errorDescription: String? { detail }

    // Do not suggest recording to evade authorization or known protection.
    var permitsCaptureSuggestion: Bool {
        let lower = detail.lowercased()
        let blocked = ["authentication is required", "log in for access", "login required",
                       "sign in", "sign-in", "private video", "private post", "paywall",
                       "drm", "not authorized", "not available in your country",
                       "cookies", "permission denied", "no space left", "disk full",
                       "read-only file system", "unable to open", "ffmpeg", "ffprobe",
                       "http error 401", "http error 403", "access denied", "forbidden"]
        return !blocked.contains { lower.contains($0) }
    }
}

struct CaptureJob {
    let captureID: UUID
    let folder: URL
    let source: CaptureSource
    let sourceURL: String
    let title: String
    let microphoneRequested: Bool
    var platform: String { source.platform }
    var sourceAttribution: String { source.attribution }
    var raw: URL { folder.appendingPathComponent("capture-raw.mp4") }

    static func make(destination: String, source: CaptureSource, sourceURL: String, title: String, microphoneRequested: Bool, audioOnly: Bool = false) throws -> CaptureJob {
        let fm = FileManager.default
        guard CaptureSource.validLabel(source.name), CaptureSource.validReference(sourceURL) else {
            throw CaptureProblem("Invalid source name or URL.")
        }
        // A capture is a distinct acquisition method, not a direct download.
        // Preserve the platform as provenance, not as the parent directory.
        let cleaned = title.components(separatedBy: CharacterSet(charactersIn: "/:\\")
            .union(.controlCharacters)).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        var name = String(cleaned.prefix(85))
        while name.utf8.count > 180 { name.removeLast() }
        while name.hasPrefix(".") { name.removeFirst() }
        name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw CaptureProblem("Please enter a visible recording name.") }

        let base = try LibraryDestination.prepare(path: destination)
            .appendingPathComponent(audioOnly ? "Audio Captures" : "Screen Capture", isDirectory: true)
        try fm.createDirectory(at: base, withIntermediateDirectories: true)
        let values = try base.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isDirectory == true, values.isSymbolicLink != true else {
            throw CaptureProblem("The capture master folder must be a real folder inside the selected destination.")
        }
        // Atomic exclusive mkdir: never merge with or replace an existing capture.
        // Names stay human-readable; repeated titles receive "(2)", "(3)", etc.
        var created: URL?
        for index in 1...9999 {
            let label = index == 1 ? name : name + " (" + String(index) + ")"
            let candidate = base.appendingPathComponent(label, isDirectory: true)
            var errorCode: Int32 = 0
            let result = candidate.path.withCString { path in
                let result = Darwin.mkdir(path, mode_t(0o700))
                if result != 0 { errorCode = errno }
                return result
            }
            if result == 0 { created = candidate; break }
            if errorCode == EEXIST { continue }
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errorCode),
                          userInfo: [NSLocalizedDescriptionKey: "Could not create the recording folder: " + candidate.lastPathComponent])
        }
        guard let folder = created else { throw CaptureProblem("Too many recordings with the same name. Choose another name.") }
        let job = CaptureJob(captureID: UUID(), folder: folder, source: source, sourceURL: sourceURL, title: name, microphoneRequested: microphoneRequested)
        try (sourceURL + "\n").write(to: folder.appendingPathComponent("source-url.txt"), atomically: true, encoding: .utf8)
        try job.writeStatus("CAPTURE_PENDING", file: "media-status.txt")
        try job.writeStatus("TRANSCRIPT_NOT_CREATED\nRecording has not completed.", file: "transcript-status.txt")
        return job
    }

    func writeStatus(_ message: String, file: String) throws {
        try (message + "\n").write(to: folder.appendingPathComponent(file), atomically: true, encoding: .utf8)
    }

    // Same output names and local Whisper implementation as direct URL downloads.
    // The unique folder ensures a new capture cannot replace existing knowledge files.
    func process(session: ProcessingSession? = nil) throws -> Bool {
        let fm = FileManager.default
        let bins = ["/opt/homebrew/bin", "/usr/local/bin"]
        guard let bin = bins.first(where: {
            fm.isExecutableFile(atPath: $0 + "/ffmpeg") && fm.isExecutableFile(atPath: $0 + "/ffprobe")
        }) else { throw CaptureProblem("FFmpeg/ffprobe missing. Raw capture retained.") }
        let ffmpeg = bin + "/ffmpeg", ffprobe = bin + "/ffprobe"
        try VideoModel.requireStream(file: raw.path, type: "video", ffprobe: ffprobe)
        try VideoModel.validatePlayable(raw.path, ffmpeg: ffmpeg, session: session)
        let video = folder.appendingPathComponent("video.mp4")
        let audio = folder.appendingPathComponent("audio.mp3")
        let audioPresent = (try? VideoModel.requireStream(file: raw.path, type: "audio", ffprobe: ffprobe)) != nil
        // SCRecordingOutput may produce separate microphone and system-audio tracks.
        // Preserve the original if remuxing; the final MP4/MP3/transcript use the same mixed audio.
        if audioPresent {
            let tracks = try VideoModel.run(ffprobe, ["-v", "error", "-select_streams", "a",
                                                        "-show_entries", "stream=index", "-of", "csv=p=0", raw.path])
                .split(whereSeparator: \.isNewline)
            guard !tracks.isEmpty, tracks.count <= 8,
                  tracks.allSatisfy({ Int($0.trimmingCharacters(in: .whitespaces)) != nil }) else {
                throw CaptureProblem("Unexpected audio tracks. Original recording retained.")
            }
            if tracks.count > 1 {
                let stagedVideo = folder.appendingPathComponent("video-pending.mp4")
                let aligned = (0..<tracks.count).map {
                    "[0:a:\($0)]aresample=async=1:first_pts=0[a\($0)]"
                }.joined(separator: ";")
                let inputs = (0..<tracks.count).map { "[a\($0)]" }.joined()
                let mix = aligned + ";" + inputs + "amix=inputs=\(tracks.count):duration=longest:normalize=1[mixed]"
                try ProcessingCommand.ffmpeg(ffmpeg, ["-nostdin", "-n", "-v", "error", "-xerror", "-i", raw.path,
                    "-filter_complex", mix, "-map", "0:v:0", "-map", "[mixed]",
                    "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", stagedVideo.path],
                    stage: "Mixing recorded audio tracks", session: session)
                try VideoModel.requireStream(file: stagedVideo.path, type: "video", ffprobe: ffprobe)
                try VideoModel.requireStream(file: stagedVideo.path, type: "audio", ffprobe: ffprobe)
                try VideoModel.validatePlayable(stagedVideo.path, ffmpeg: ffmpeg, session: session)
                try fm.moveItem(at: stagedVideo, to: video)
            } else {
                try fm.moveItem(at: raw, to: video)
            }
        } else {
            try fm.moveItem(at: raw, to: video)
        }
        try writeStatus("VIDEO_SAVED\nVideo validated. System audio requested; " +
                        (microphoneRequested ? "microphone requested; verify audible narration." : "microphone disabled."),
                        file: "media-status.txt")
        guard audioPresent else {
            try writeStatus("VIDEO_SAVED_NO_AUDIO_STREAM\nNo MP3 generated.", file: "media-status.txt")
            try writeStatus("TRANSCRIPT_NOT_CREATED\nRecording contains no audio stream.", file: "transcript-status.txt")
            return false
        }
        do {
            let staged = folder.appendingPathComponent("audio-pending.mp3")
            try ProcessingCommand.ffmpeg(ffmpeg, ["-nostdin", "-n", "-v", "error", "-xerror", "-i", video.path,
                                         "-map", "0:a:0", "-vn", "-c:a", "libmp3lame", "-b:a", "192k",
                                         "-ar", "44100", staged.path], stage: "Extracting recorded audio", session: session)
            try VideoModel.requireStream(file: staged.path, type: "audio", ffprobe: ffprobe)
            try VideoModel.validatePlayable(staged.path, ffmpeg: ffmpeg, session: session)
            try fm.moveItem(at: staged, to: audio)
            try writeStatus("VIDEO_AND_AUDIO_SAVED\nMP4 and MP3 validated. Verify audible playback" +
                            (microphoneRequested ? " and narration." : "."), file: "media-status.txt")
        } catch {
            try? writeStatus("VIDEO_SAVED_AUDIO_FAILED\n" + error.localizedDescription, file: "media-status.txt")
            try? writeStatus("TRANSCRIPT_NOT_CREATED\nAudio conversion failed.", file: "transcript-status.txt")
            throw error
        }
        do {
            let text = try VideoModel.localTranscription(audioPath: audio.path, outputFolder: folder.path, ffmpeg: ffmpeg, session: session)
            session?.begin("Saving capture transcript")
            let markdown = "# " + title + "\n\nSource: " + source.markdownName +
                "\n\nPlatform: " + (platform == "Screen Capture" ? "Not identified as a supported platform" : platform) +
                "\n\nSource URL: " + (sourceURL.isEmpty ? "Not provided" : sourceURL) +
                "\n\nSource attribution: " + sourceAttribution.replacingOccurrences(of: "_", with: " ") +
                "\n\nCapture method: user-initiated screen recording.\n" +
                "Microphone requested: " + (microphoneRequested ? "Yes" : "No") + "\n\n" +
                "Transcript source: Local whisper.cpp speech recognition; machine-generated, not independently verified.\n\n## Transcript\n\n" +
                text + "\n"
            try markdown.write(to: folder.appendingPathComponent("transcript.md"), atomically: true, encoding: .utf8)
            try writeStatus("TRANSCRIPT_CREATED_FROM_LOCAL_AUDIO\nTranscript: transcript.md", file: "transcript-status.txt")
            return true
        } catch {
            try writeStatus("TRANSCRIPT_NOT_CREATED\n" + error.localizedDescription, file: "transcript-status.txt")
            return false
        }
    }
}

struct CaptureProblem: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

@available(macOS 15.0, *)
private final class CaptureDelegate: NSObject, SCRecordingOutputDelegate, SCStreamDelegate {
    let started: @MainActor () -> Void
    let finished: @MainActor () -> Void
    let failed: @MainActor (Error) -> Void
    let streamFailed: @MainActor (Error) -> Void

    init(started: @escaping @MainActor () -> Void,
         finished: @escaping @MainActor () -> Void,
         failed: @escaping @MainActor (Error) -> Void,
         streamFailed: @escaping @MainActor (Error) -> Void) {
        self.started = started; self.finished = finished; self.failed = failed
        self.streamFailed = streamFailed
    }

    func recordingOutputDidStartRecording(_ recordingOutput: SCRecordingOutput) {
        Task { @MainActor in self.started() }
    }
    func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) {
        Task { @MainActor in self.finished() }
    }
    func recordingOutput(_ recordingOutput: SCRecordingOutput, didFailWithError error: any Error) {
        Task { @MainActor in self.failed(error) }
    }
    func stream(_ stream: SCStream, didStopWithError error: any Error) {
        Task { @MainActor in self.streamFailed(error) }
    }
}

@available(macOS 15.0, *)
@MainActor
final class CaptureCoordinator: NSObject {
    private enum State { case selecting, starting, recording, stopping, finished }
    private var state = State.selecting
    private let editor = RegionEditor()
    private let outline = RegionOutline()
    private var stream: SCStream?
    private var output: SCRecordingOutput?
    private var bridge: CaptureDelegate?
    private var item: NSStatusItem?
    private var job: CaptureJob?
    private var deadline: Task<Void, Never>?
    private var startedAt: Date?
    private var recordingIndicatorTask: Task<Void, Never>?
    private lazy var brightRecordingDot = makeRecordingDot(bright: true)
    private lazy var dimRecordingDot = makeRecordingDot(bright: false)
    private var recordingMicrophone = false
    private var failurePending: Error?
    private var streamStopped = false
    private var recordingFinished = false
    private var stopInFlight = false
    private let update: (String, Bool) -> Void
    private let complete: (Result<CaptureJob?, Error>, CaptureJob?) -> Void
    private let destination: String
    private let source: CaptureSource
    private let sourceURL: String
    private let title: String

    init(destination: String, source: CaptureSource, sourceURL: String, title: String,
         update: @escaping (String, Bool) -> Void,
         complete: @escaping (Result<CaptureJob?, Error>, CaptureJob?) -> Void) {
        self.destination = destination; self.source = source
        self.sourceURL = sourceURL; self.title = title
        self.update = update; self.complete = complete
    }

    func select() {
        guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
            finish(.failure(CaptureProblem("Allow Screen & System Audio Recording in System Settings > Privacy & Security, then reopen the app.")))
            return
        }
        editor.begin(initial: nil) { [weak self] choice in
            guard let self else { return }
            switch choice {
            case .cancel: self.finish(.success(nil))
            case .record(let selection): self.begin(selection)
            }
        }
    }

    private func begin(_ selection: CaptureSelection) {
        guard state == .selecting else { return }
        state = .starting
        update("Starting screen recording… wait for the recording indicator.", false)
        Task {
            do { try await start(selection) }
            catch { fail(error) }
        }
    }

    // The window list is shown only after the user selects Window. Never record an
    // arbitrary display if the chosen window closes or its identity changes.
    private func chooseWindow() async throws -> (CGWindowID, pid_t)? {
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let candidates = content.windows.filter {
            $0.windowLayer == 0 && $0.isOnScreen && $0.frame.width >= 16 && $0.frame.height >= 16 &&
            $0.owningApplication != nil && $0.owningApplication?.processID != ownPID
        }
        guard !candidates.isEmpty else { throw CaptureProblem("No open windows are available to record.") }
        let alert = NSAlert()
        alert.messageText = "Choose a Window to Record"
        alert.informativeText = "Choose an open window. Only its image will be recorded. System audio may also include other apps; record only material you are authorized to record."
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 420, height: 28), pullsDown: false)
        popup.addItem(withTitle: "Select a window…")
        for window in candidates {
            let app = window.owningApplication?.applicationName ?? "Application"
            let title = window.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            popup.addItem(withTitle: String((app + " — " + (title.isEmpty ? "Untitled window" : title)).prefix(90)) +
                              " (#" + String(window.windowID) + ")")
        }
        alert.accessoryView = popup
        alert.addButton(withTitle: "Start Recording")
        alert.addButton(withTitle: "Exit Capture").keyEquivalent = "\u{1b}"
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let index = popup.indexOfSelectedItem - 1
        guard candidates.indices.contains(index), let owner = candidates[index].owningApplication else {
            throw CaptureProblem("No window selected. Choose Window and select a specific window.")
        }
        return (candidates[index].windowID, owner.processID)
    }

    private func authorizeMicrophone() async throws {
        let granted: Bool
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: granted = true
        case .notDetermined: granted = await AVCaptureDevice.requestAccess(for: .audio)
        case .denied, .restricted: granted = false
        @unknown default: granted = false
        }
        guard granted else {
            throw CaptureProblem("Microphone permission was not granted. Enable it in System Settings > Privacy & Security > Microphone, or start a new recording with Microphone unchecked.")
        }
    }

    private func start(_ selection: CaptureSelection) async throws {
        let region = selection.region
        let options = selection.options
        var selectedWindow: (CGWindowID, pid_t)?
        if options.mode == .window {
            guard let target = try await chooseWindow() else { finish(.success(nil)); return }
            selectedWindow = target
        }
        if options.includesMicrophone { try await authorizeMicrophone() }
        guard state == .starting else { return }
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        let filter: SCContentFilter
        let config = SCStreamConfiguration()
        let w: CGFloat, h: CGFloat
        var targetMetadata: [String: Any]
        if let target = selectedWindow {
            guard let window = content.windows.first(where: {
                $0.windowID == target.0 && $0.owningApplication?.processID == target.1 &&
                $0.isOnScreen && $0.windowLayer == 0
            }) else { throw CaptureProblem("The chosen window is no longer available. Select it again.") }
            filter = SCContentFilter(desktopIndependentWindow: window)
            let size = filter.contentRect.size
            let scale = CGFloat(filter.pointPixelScale)
            guard size.width.isFinite, size.height.isFinite, scale.isFinite, scale > 0,
                  size.width >= 16, size.height >= 16 else { throw CaptureProblem("Invalid window size.") }
            w = size.width * scale; h = size.height * scale
            targetMetadata = ["window_id": window.windowID,
                              "window_application": window.owningApplication?.applicationName ?? "Application",
                              "window_points": ["width": size.width, "height": size.height]]
        } else {
            guard options.mode != .window,
                  let display = content.displays.first(where: { $0.displayID == region.displayID }),
                  let screen = NSScreen.withDisplayID(region.displayID),
                  options.isValid(region: region.rect, displayBounds: CGRect(origin: .zero, size: screen.frame.size))
            else { throw CaptureProblem("Screen selection is no longer available.") }
            let own = content.applications.filter { $0.processID == ProcessInfo.processInfo.processIdentifier }
            filter = SCContentFilter(display: display, excludingApplications: own, exceptingWindows: [])
            if options.shouldCrop { config.sourceRect = region.rect }
            let scale = screen.backingScaleFactor
            w = region.rect.width * scale; h = region.rect.height * scale
            targetMetadata = ["display_id": region.displayID,
                              "display_points": ["width": screen.frame.width, "height": screen.frame.height],
                              "region_points": ["x": region.rect.minX, "y": region.rect.minY,
                                                "width": region.rect.width, "height": region.rect.height]]
        }
        let factor = min(1, 1920 / w, 1920 / h)
        config.width = max(2, Int(w * factor) / 2 * 2)
        config.height = max(2, Int(h * factor) / 2 * 2)
        config.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        config.queueDepth = 4
        config.showsCursor = options.includesCursor
        config.capturesAudio = true
        config.excludesCurrentProcessAudio = true
        config.captureMicrophone = options.includesMicrophone
        recordingMicrophone = options.includesMicrophone

        let job = try CaptureJob.make(destination: destination, source: source, sourceURL: sourceURL, title: title, microphoneRequested: options.includesMicrophone)
        self.job = job
        var metadata: [String: Any] = [
            "method": "screen-capture", "capture_id": job.captureID.uuidString,
            "recording_title": job.title, "source_url": sourceURL, "platform": job.platform,
            "source_name": job.source.name,
            "source_url_provided": !sourceURL.isEmpty, "source_attribution": job.sourceAttribution,
            "requested_at": ISO8601DateFormatter().string(from: Date()),
            "capture_mode": options.mode.rawValue, "cursor_requested": options.includesCursor,
            "output_width": config.width, "output_height": config.height,
            "system_audio_requested": true, "microphone_enabled": options.includesMicrophone, "fps_requested": 30
        ]
        metadata.merge(targetMetadata) { _, new in new }
        let data = try JSONSerialization.data(withJSONObject: metadata, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: job.folder.appendingPathComponent("capture-metadata.json"), options: .atomic)

        let delegate = CaptureDelegate(
            started: { [weak self] in self?.didStart() },
            finished: { [weak self] in self?.didFinish() },
            failed: { [weak self] error in self?.fail(error) },
            streamFailed: { [weak self] error in self?.streamEnded(error) })
        let recordingConfig = SCRecordingOutputConfiguration()
        recordingConfig.outputURL = job.raw
        guard recordingConfig.availableOutputFileTypes.contains(.mp4),
              recordingConfig.availableVideoCodecTypes.contains(.h264) else {
            throw CaptureProblem("Native H.264 MP4 recording is unavailable.")
        }
        recordingConfig.outputFileType = .mp4
        recordingConfig.videoCodecType = .h264
        let recording = SCRecordingOutput(configuration: recordingConfig, delegate: delegate)
        let stream = SCStream(filter: filter, configuration: config, delegate: delegate)
        try stream.addRecordingOutput(recording)
        self.bridge = delegate; self.stream = stream; self.output = recording
        // The user gets a visible stop control before the stream can start.
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "Starting Capture…"
        item.button?.toolTip = "Screen recording is starting. Click to stop."
        item.button?.imagePosition = .imageLeft
        item.button?.target = self
        item.button?.action = #selector(stopFromMenu(_:))
        self.item = item
        // Hide the app so the browser is visible; the menu-bar control remains.
        NSApp.hide(nil)
        if options.shouldCrop { outline.show(region) }
        armTimeout(seconds: 25, message: "Recording did not start in time.")
        do {
            try await stream.startCapture()
        } catch {
            // No live stream was established. If stopping was requested while
            // starting, its eventual callback is ignored after completion.
            streamStopped = true
            fail(error)
        }
    }

    private func armTimeout(seconds: UInt64, message: String) {
        deadline?.cancel()
        deadline = Task { [weak self] in
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self?.fail(CaptureProblem(message))
        }
    }

    private func didStart() {
        guard state == .starting else { return }
        deadline?.cancel()
        state = .recording
        startedAt = Date()
        beginRecordingIndicator()
        update("Recording screen + system audio" + (recordingMicrophone ? " + microphone" : "") + ". Click Stop Capture in the menu bar.", true)
    }

    private func makeRecordingDot(bright: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 12, height: 12), flipped: false) { rect in
            NSColor.systemRed.withAlphaComponent(bright ? 1.0 : 0.35).setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }

    private func beginRecordingIndicator() {
        endRecordingIndicator()
        let started = ProcessInfo.processInfo.systemUptime
        refreshRecordingIndicator(started: started)
        recordingIndicatorTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled, let self, self.state == .recording else { return }
                self.refreshRecordingIndicator(started: started)
            }
        }
    }

    private func refreshRecordingIndicator(started: TimeInterval) {
        guard state == .recording, let button = item?.button else { return }
        let sample = RecordingIndicatorPolicy.sample(
            elapsed: ProcessInfo.processInfo.systemUptime - started,
            reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        button.image = sample.bright ? brightRecordingDot : dimRecordingDot
        button.title = "Stop Capture · " + sample.elapsed + (recordingMicrophone ? " · Mic On" : "")
        button.toolTip = recordingMicrophone ?
            "Screen and microphone recording is active. Click to stop." :
            "Screen recording is active. Click to stop."
    }

    private func endRecordingIndicator() {
        recordingIndicatorTask?.cancel()
        recordingIndicatorTask = nil
        item?.button?.image = nil
    }

    @objc private func stopFromMenu(_ sender: Any?) { stop() }

    func stop() {
        guard state != .finished, state != .selecting, !stopInFlight else { return }
        guard let stream else { return }
        state = .stopping
        stopInFlight = true
        endRecordingIndicator()
        item?.button?.title = "Saving Capture…"
        item?.button?.toolTip = "Stopping and saving the recording."
        update("Stopping and finalizing the recording…", false)
        armTimeout(seconds: 35, message: "Recording finalization timed out. Any raw file was preserved.")
        Task {
            do {
                try await stream.stopCapture()
                guard state != .finished else { return }
                stopInFlight = false
                streamStopped = true
                resolveIfStopped()
            } catch {
                guard state != .finished else { return }
                stopInFlight = false
                failurePending = failurePending ?? error
                if streamStopped { resolveIfStopped(); return }
                // A failed stop is ambiguous. Keep a visible stop control and
                // offer another explicit stop (or quit) instead of hiding it.
                deadline?.cancel()
                endRecordingIndicator()
                item?.button?.title = "⚠ Retry Stop Capture"
                item?.button?.toolTip = "Recording stop could not be confirmed. Click to retry."
                update("Could not confirm capture stopped. Retry Stop Capture; if still active, quit the app.", true)
                NSApp.unhide(nil)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }

    private func didFinish() {
        guard state != .finished else { return }
        recordingFinished = true
        if state == .recording { stop() }
        resolveIfStopped()
    }

    private func streamEnded(_ error: Error) {
        guard state != .finished else { return }
        streamStopped = true
        failurePending = failurePending ?? error
        endRecordingIndicator()
        resolveIfStopped()
    }

    private func resolveIfStopped() {
        guard streamStopped, state != .finished else { return }
        if let failurePending {
            if let job {
                try? job.writeStatus("CAPTURE_FAILED\n" + failurePending.localizedDescription + "\nRaw file, if any, retained.", file: "media-status.txt")
            }
            finish(.failure(failurePending))
            return
        }
        guard recordingFinished else { return }
        guard let job else { fail(CaptureProblem("Capture did not create a destination.")); return }
        guard let size = try? job.raw.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size > 0 else { fail(CaptureProblem("Recording file is empty or missing.")); return }
        if let startedAt {
            let note = "CAPTURE_FINALIZED\nElapsed seconds: " + String(Int(Date().timeIntervalSince(startedAt)))
            try? job.writeStatus(note, file: "media-status.txt")
        }
        finish(.success(job))
    }

    private func fail(_ error: Error) {
        guard state != .finished else { return }
        failurePending = failurePending ?? error
        endRecordingIndicator()
        if stream == nil || streamStopped {
            streamStopped = true
            resolveIfStopped()
            return
        }
        if stopInFlight {
            // Keep the stop indicator visible while the OS reports completion.
            item?.button?.title = "⚠ Capture stopping"
            item?.button?.toolTip = "Waiting for macOS to stop recording."
            update("Waiting for macOS to stop capture. If it remains active, quit the app.", false)
            NSApp.unhide(nil)
        } else {
            stop()
        }
    }

    private func finish(_ result: Result<CaptureJob?, Error>) {
        guard state != .finished else { return }
        state = .finished
        endRecordingIndicator()
        deadline?.cancel()
        deadline = nil
        outline.hide()
        if let item { NSStatusBar.system.removeStatusItem(item) }
        item = nil; stream = nil; output = nil; bridge = nil
        NSApp.unhide(nil)
        NSApp.activate(ignoringOtherApps: true)
        complete(result, job)
    }
}
