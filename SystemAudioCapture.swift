import AppKit
import AVFoundation
import AudioToolbox
import CoreAudio
import Dispatch
import Foundation

// Private global stereo tap: never switches the user's output device, never mutes
// playback, and never opens a microphone or a screen capture stream.
//
// Sendability is manually enforced here, not assumed for arbitrary Core Audio
// objects. The lifecycle queue exclusively owns tap/device/ioProc/file/running.
// The samples queue exclusively owns frames/writeError and the IO callback's
// captured file reference. Stop detaches the IO callback and drains samples
// before disposing its file. Nothing on the samples queue calls the lifecycle
// queue or main actor. Lifecycle entry points have executable queue assertions.
@available(macOS 14.2, *)
private final class AudioTapWriter: @unchecked Sendable {
    private let lifecycle: DispatchQueue
    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var ioProc: AudioDeviceIOProcID?
    private var file: ExtAudioFileRef?
    private var running = false
    // All sample callbacks and reads of these counters use this queue.
    private let samples = DispatchQueue(label: "com.hartbeatos.audio.samples")
    private var frames: UInt64 = 0
    private var writeError: OSStatus = noErr

    init(lifecycle: DispatchQueue) {
        self.lifecycle = lifecycle
    }

    private func check(_ result: OSStatus, _ action: String) throws {
        guard result == noErr else {
            throw CaptureProblem(action + " (Core Audio status " + String(result) + "). Check System Audio Recording permission and your output device.")
        }
    }

    func start(at url: URL) throws {
        dispatchPrecondition(condition: .onQueue(lifecycle))
        do {
            let description = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
            description.name = "HartBeat OS System Audio"
            description.isPrivate = true
            description.muteBehavior = .unmuted
            try check(AudioHardwareCreateProcessTap(description, &tap), "Could not create system audio tap")
            var address = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat,
                mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var format = AudioStreamBasicDescription()
            var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
            try check(AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &format), "Could not read audio format")
            // Use only linear PCM with an unambiguous frame size.
            guard format.mFormatID == kAudioFormatLinearPCM, format.mBytesPerFrame > 0,
                  format.mChannelsPerFrame == 2, format.mSampleRate.isFinite,
                  format.mSampleRate > 0 else { throw CaptureProblem("Unsupported system audio format.") }
            let aggregate: [String: Any] = [
                kAudioAggregateDeviceNameKey: "HartBeat OS Private Audio Capture",
                kAudioAggregateDeviceUIDKey: UUID().uuidString,
                kAudioAggregateDeviceIsPrivateKey: true,
                kAudioAggregateDeviceTapAutoStartKey: true,
                kAudioAggregateDeviceTapListKey: [[
                    kAudioSubTapUIDKey: description.uuid.uuidString,
                    kAudioSubTapDriftCompensationKey: true
                ]]
            ]
            try check(AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &device), "Could not create private recording device")

            // Store a lossless PCM CAF (large recordings do not hit WAV's 4 GB limit).
            var diskFormat = AudioStreamBasicDescription(mSampleRate: format.mSampleRate,
                mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
                mBytesPerPacket: 8, mFramesPerPacket: 1, mBytesPerFrame: 8,
                mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
            try check(ExtAudioFileCreateWithURL(url as CFURL, kAudioFileCAFType,
                &diskFormat, nil, 0, &file), "Could not create audio file")
            guard let file else { throw CaptureProblem("Audio file could not be opened.") }
            try check(ExtAudioFileSetProperty(file, kExtAudioFileProperty_ClientDataFormat,
                UInt32(MemoryLayout<AudioStreamBasicDescription>.size), &format), "Could not configure audio writer")
            try check(ExtAudioFileWriteAsync(file, 0, nil), "Could not initialize audio writer")
            let bytesPerFrame = format.mBytesPerFrame
            let expectedBuffers: UInt32 = (format.mFormatFlags & kAudioFormatFlagIsNonInterleaved) != 0 ? 2 : 1
            try check(AudioDeviceCreateIOProcIDWithBlock(&ioProc, device, samples) { [weak self] _, input, _, _, _ in
                guard let self, self.writeError == noErr else { return }
                guard input.pointee.mNumberBuffers == expectedBuffers else {
                    self.writeError = OSStatus(-50); return
                }
                let first = input.pointee.mBuffers
                guard first.mData != nil, first.mDataByteSize > 0 else { return }
                guard first.mDataByteSize % bytesPerFrame == 0 else {
                    self.writeError = OSStatus(-50); return
                }
                let count = first.mDataByteSize / bytesPerFrame
                guard count > 0 else { return }
                let result = ExtAudioFileWriteAsync(file, count, input)
                if result == noErr { self.frames += UInt64(count) }
                else { self.writeError = result }
            }, "Could not attach audio recorder")
            guard let ioProc else { throw CaptureProblem("Core Audio did not return a recording callback.") }
            try check(AudioDeviceStart(device, ioProc), "Could not start recording")
            running = true
        } catch {
            // Preserve the initial error. The owner checks needsStop after
            // this attempt and retains the recorder if any resources remain.
            _ = try? stop()
            throw error
        }
    }

    // Only the owner queue invokes start/stop. Never dispose the file while Core
    // Audio can still deliver buffers; an ambiguous stop keeps the recorder alive.
    func stop() throws -> UInt64 {
        dispatchPrecondition(condition: .onQueue(lifecycle))
        if running, let ioProc {
            try check(AudioDeviceStop(device, ioProc), "Could not stop audio recording")
            running = false
        }
        if let ioProc {
            try check(AudioDeviceDestroyIOProcID(device, ioProc), "Could not detach audio recorder")
            self.ioProc = nil
        }
        let snapshot = samples.sync { (frames, writeError) }
        var finalError = snapshot.1
        if let file {
            let result = ExtAudioFileDispose(file)
            self.file = nil
            if finalError == noErr { finalError = result }
        }
        if device != kAudioObjectUnknown {
            let result = AudioHardwareDestroyAggregateDevice(device)
            if result == noErr { device = kAudioObjectUnknown }
            else if finalError == noErr { finalError = result }
        }
        if tap != kAudioObjectUnknown, device == kAudioObjectUnknown {
            let result = AudioHardwareDestroyProcessTap(tap)
            if result == noErr { tap = kAudioObjectUnknown }
            else if finalError == noErr { finalError = result }
        }
        try check(finalError, "Audio recording could not be finalized completely")
        return snapshot.0
    }
    func reportedWriteError() -> OSStatus {
        dispatchPrecondition(condition: .notOnQueue(samples))
        return samples.sync { writeError }
    }

    // Only the owner queue reads this property.
    var needsStop: Bool {
        dispatchPrecondition(condition: .onQueue(lifecycle))
        return running || ioProc != nil || device != kAudioObjectUnknown || tap != kAudioObjectUnknown
    }
}

struct SystemAudioJob {
    let capture: CaptureJob
    let transcribe: Bool
    var raw: URL { capture.folder.appendingPathComponent("audio-original.caf") }
    var folder: URL { capture.folder }

    func process(session: ProcessingSession? = nil) throws -> String {
        let fm = FileManager.default
        let bins = ["/opt/homebrew/bin", "/usr/local/bin"]
        guard let bin = bins.first(where: { fm.isExecutableFile(atPath: $0 + "/ffmpeg") && fm.isExecutableFile(atPath: $0 + "/ffprobe") }) else {
            throw CaptureProblem("FFmpeg/ffprobe missing. Original audio retained.")
        }
        let ffmpeg = bin + "/ffmpeg", ffprobe = bin + "/ffprobe"
        try VideoModel.requireStream(file: raw.path, type: "audio", ffprobe: ffprobe)
        try VideoModel.validatePlayable(raw.path, ffmpeg: ffmpeg, session: session)
        let staged = folder.appendingPathComponent("audio-pending.mp3")
        let audio = folder.appendingPathComponent("audio.mp3")
        try ProcessingCommand.ffmpeg(ffmpeg, ["-nostdin", "-n", "-v", "error", "-xerror", "-i", raw.path,
            "-map", "0:a:0", "-vn", "-c:a", "libmp3lame", "-b:a", "192k", "-ar", "44100", staged.path],
            stage: "Exporting recorded audio", session: session)
        try VideoModel.requireStream(file: staged.path, type: "audio", ffprobe: ffprobe)
        try VideoModel.validatePlayable(staged.path, ffmpeg: ffmpeg, session: session)
        try fm.moveItem(at: staged, to: audio)
        // An all-zero or nearly silent tap may indicate denied permission, no
        // playback, or an unsupported route. Do not manufacture a transcript.
        session?.begin("Checking audible signal")
        let levels = try VideoModel.run(ffmpeg, ["-nostdin", "-hide_banner", "-i", raw.path,
            "-af", "volumedetect", "-vn", "-f", "null", "-"])
        let pieces = levels.components(separatedBy: "max_volume: ")
        var peak: Double?
        if pieces.count > 1, let last = pieces.last,
           let token = last.split(whereSeparator: { $0.isWhitespace }).first {
            peak = Double(String(token))
        }
        if let peak, peak <= -90 {
            try capture.writeStatus("AUDIO_SAVED_NEAR_SILENCE\nOriginal and MP3 retained. Check playback and System Audio Recording permission.", file: "media-status.txt")
            try capture.writeStatus("TRANSCRIPT_NOT_CREATED\nNo audible signal detected.", file: "transcript-status.txt")
            return "Audio saved, but near silence detected. Check playback and recording permission."
        }
        try capture.writeStatus("AUDIO_SAVED\nOriginal CAF and MP3 validated. Verify audible playback; no video recorded.", file: "media-status.txt")
        guard transcribe else {
            try capture.writeStatus("TRANSCRIPT_NOT_REQUESTED", file: "transcript-status.txt")
            return "System audio saved. Transcript not requested."
        }
        do {
            let words = try VideoModel.localTranscription(audioPath: audio.path, outputFolder: folder.path, ffmpeg: ffmpeg, session: session)
            session?.begin("Saving system audio transcript")
            let markdown = "# " + capture.title + "\n\nSource: " + capture.source.markdownName +
                "\n\nCapture method: user-initiated system audio recording (no screen or microphone)." +
                "\n\nTranscript source: Local whisper.cpp; machine-generated, not independently verified. Non-speech audio may not transcribe reliably.\n\n## Transcript\n\n" + words + "\n"
            try markdown.write(to: folder.appendingPathComponent("transcript.md"), atomically: true, encoding: .utf8)
            try capture.writeStatus("TRANSCRIPT_CREATED_FROM_LOCAL_AUDIO\nTranscript: transcript.md", file: "transcript-status.txt")
            return "System audio and transcript saved."
        } catch {
            try capture.writeStatus("TRANSCRIPT_NOT_CREATED\n" + error.localizedDescription, file: "transcript-status.txt")
            return "System audio saved; transcript not created. See transcript-status.txt."
        }
    }
}

@available(macOS 14.2, *)
@MainActor
final class SystemAudioCoordinator: NSObject {
    private let job: SystemAudioJob
    private let recorder: AudioTapWriter
    private let owner: DispatchQueue
    private var item: NSStatusItem?
    private var ready = false
    private var stopping = false
    private var failedStart: Error?
    private var monitor: Task<Void, Never>?
    private let update: (String, Bool) -> Void
    private let complete: (Result<SystemAudioJob, Error>) -> Void

    init(job: SystemAudioJob, update: @escaping (String, Bool) -> Void,
         complete: @escaping (Result<SystemAudioJob, Error>) -> Void) {
        let owner = DispatchQueue(label: "com.hartbeatos.audio.lifecycle")
        self.owner = owner
        self.recorder = AudioTapWriter(lifecycle: owner)
        self.job = job; self.update = update; self.complete = complete
    }

    func start() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "Starting Audio…"
        item.button?.target = self
        item.button?.action = #selector(stopFromMenu(_:))
        self.item = item
        let recorder = self.recorder, raw = job.raw
        owner.async { [self, recorder, raw] in
            let result = Result { try recorder.start(at: raw) }
            let needsStop = recorder.needsStop
            DispatchQueue.main.async { [self] in
                switch result {
                case .success:
                    self.ready = true
                    self.item?.button?.title = "🔴 Stop Audio"
                    self.update("Recording system audio. Click Stop Audio when finished.", true)
                    self.beginMonitor()
                case .failure(let error):
                    if needsStop {
                        self.failedStart = error
                        self.ready = true
                        self.item?.button?.title = "⚠ Retry Stop Audio"
                        self.update("Audio setup failed; retry Stop Audio to release recording resources.", true)
                    } else { self.finish(.failure(error)) }
                }
            }
        }
    }

    // A separate main-actor method makes the monitor's weak ownership explicit
    // without inheriting the strong captures of the temporary start closures.
    private func beginMonitor() {
        monitor = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, let self, self.ready, !self.stopping else { return }
                let status = self.recorder.reportedWriteError()
                if status != noErr {
                    self.failedStart = CaptureProblem("Audio writer reported error " + String(status) + ". Original retained.")
                    self.stop()
                    return
                }
            }
        }
    }

    @objc private func stopFromMenu(_ sender: Any?) { stop() }
    func stop() {
        guard ready, !stopping else { return }
        stopping = true
        monitor?.cancel(); monitor = nil
        item?.button?.title = "Saving Audio…"
        update("Stopping and finalizing audio…", false)
        let recorder = self.recorder
        owner.async { [self, recorder] in
            let result = Result { try recorder.stop() }
            let needsStop = recorder.needsStop
            DispatchQueue.main.async { [self] in
                self.stopping = false
                switch result {
                case .success(let frames):
                    if let error = self.failedStart { self.finish(.failure(error)) }
                    else if frames == 0 { self.finish(.failure(CaptureProblem("No audio frames received. Check system audio permission and playback."))) }
                    else { self.finish(.success(self.job)) }
                case .failure(let error):
                    if needsStop {
                        self.failedStart = self.failedStart ?? error
                        self.item?.button?.title = "⚠ Retry Stop Audio"
                        self.update("Could not release audio recording. Retry Stop Audio; if necessary quit the app.", true)
                    } else { self.finish(.failure(error)) }
                }
            }
        }
    }

    private func finish(_ result: Result<SystemAudioJob, Error>) {
        ready = false
        monitor?.cancel(); monitor = nil
        if let item { NSStatusBar.system.removeStatusItem(item) }
        item = nil
        NSApp.activate(ignoringOtherApps: true)
        complete(result)
    }
}
