import Foundation
import SwiftUI
import AppKit
import CryptoKit

// Pinned upstream whisper.cpp GGML artifacts. SHA-256 values are from the
// respective upstream file pages; no remote catalog or executable is trusted.
struct WhisperModelSpec: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let purpose: String
    let size: Int64              // approximate download size, bytes
    let minimumGiB: UInt64      // conservative product recommendation, not runtime limit
    let sha256: String
    let revision: String

    var fileName: String { "ggml-" + id + ".bin" }
    var url: URL {
        URL(string: "https://huggingface.co/ggerganov/whisper.cpp/resolve/" + revision + "/" + fileName)!
    }
    var sizeLabel: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    static let catalog: [Self] = [
        .init(id: "base", name: "Base", purpose: "Lightweight fallback", size: 148_000_000,
              minimumGiB: 0, sha256: "60ed5bc3dd14eea856493d334349b405782ddcaf0028d4b5df4088345fba2efe",
              revision: "0b364b566045a405be7225ee1e415a073e04da77"),
        .init(id: "small", name: "Small", purpose: "Fast • modest memory", size: 488_000_000,
              minimumGiB: 8, sha256: "1be3a9b2063867b937e64e2ec7483364a79917e157fa98c5d94b5c1fffea987b",
              revision: "0b364b566045a405be7225ee1e415a073e04da77"),
        .init(id: "medium", name: "Medium", purpose: "Higher accuracy • moderate memory", size: 1_530_000_000,
              minimumGiB: 12, sha256: "6c14d5adee5f86394037b4e4e8b59f1673b6cee10e3cf0b11bbdbee79c156208",
              revision: "0b364b566045a405be7225ee1e415a073e04da77"),
        .init(id: "large-v3-turbo", name: "Large v3 Turbo", purpose: "Balanced • high accuracy and speed", size: 1_625_000_000,
              minimumGiB: 16, sha256: "1fc70f774d38eb169993ac391eea357ef47c88757ef72ee5943879b7e8e2bc69",
              revision: "fb5ed9369c26eaf08392504d8446da431e0fffb9"),
        .init(id: "large-v3", name: "Large v3", purpose: "Maximum accuracy", size: 3_100_000_000,
              minimumGiB: 32, sha256: "64d182b440b98d5203c4f9bd541544d84c605196c4f7b845dfa11fb23594d1e2",
              revision: "c521a4b02f422512d734391fdf08bb08c0862f68")
    ]
}

enum WhisperModelStore {
    static var ramGiB: UInt64 { ProcessInfo.processInfo.physicalMemory / (1024 * 1024 * 1024) }
    static var hardwareLabel: String {
        #if arch(arm64)
        let architecture = "Apple Silicon"
        #else
        let architecture = "Intel"
        #endif
        return "\(architecture) • \(ramGiB) GB unified/system memory • \(ProcessInfo.processInfo.processorCount) CPU cores"
    }

    static var directory: URL {
        URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
            .appendingPathComponent(".local/share/whisper.cpp/models", isDirectory: true)
    }
    static var searchDirectories: [String] {
        let home = NSHomeDirectory()
        return [directory.path, home + "/whisper.cpp/models", home + "/Library/Application Support/whisper.cpp/models",
                "/opt/homebrew/share/whisper-cpp/models", "/usr/local/share/whisper-cpp/models"]
    }
    static func recommended(ram: UInt64) -> WhisperModelSpec {
        WhisperModelSpec.catalog.last(where: { ram >= $0.minimumGiB }) ?? WhisperModelSpec.catalog[0]
    }
    static func recommended() -> WhisperModelSpec { recommended(ram: ramGiB) }
    static func diskFree() -> Int64? {
        let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
        return (attrs?[.systemFreeSize] as? NSNumber)?.int64Value
    }
    static func requiredFree(_ spec: WhisperModelSpec) -> Int64 {
        // Allow space for URLSession temporary file and a local verified staging copy,
        // plus 1 GB headroom. No model is deleted to make room.
        spec.size * 2 + 1_000_000_000
    }
    static func makeDirectory() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }
    static func detectedPath(_ spec: WhisperModelSpec) -> String? {
        for folder in searchDirectories {
            let path = folder + "/" + spec.fileName
            guard VideoModel.validModel(path),
                  let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size]) as? NSNumber,
                  abs(size.int64Value - spec.size) <= spec.size / 20 else { continue }
            return path
        }
        return nil
    }
    static func autoModel() -> String? {
        // Pick the strongest appropriate catalog model first, never silently
        // load one beyond the product's RAM recommendation.
        for spec in WhisperModelSpec.catalog.reversed() where ramGiB >= spec.minimumGiB {
            if let path = detectedPath(spec) { return path }
        }
        // Preserve backwards compatibility with recognized lightweight English models.
        for name in ["ggml-small.en.bin", "ggml-base.en.bin", "ggml-tiny.bin", "ggml-tiny.en.bin"] {
            if name == "ggml-small.en.bin" && ramGiB < 8 { continue }
            for dir in searchDirectories where VideoModel.validModel(dir + "/" + name) {
                return dir + "/" + name
            }
        }
        // Other quantized/custom models can be selected explicitly.
        return nil
    }
    static func verify(_ file: URL, spec: WhisperModelSpec, isCancelled: () -> Bool = { false }) throws {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var digest = SHA256()
        while true {
            if isCancelled() { throw CancellationError() }
            guard let block = try handle.read(upToCount: 1_048_576), !block.isEmpty else { break }
            digest.update(data: block)
        }
        let actual = digest.finalize().map { String(format: "%02x", Int($0)) }.joined()
        guard actual == spec.sha256 else {
            throw ModelManagerError("SHA-256 did not match the official model. No existing model was replaced.")
        }
    }
}

struct ModelManagerError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

// One dedicated URLSession per install, with a serial delegate queue. Network
// bytes and digest are processed off the UI thread; only verified files enter
// the normal model search path.
private final class WhisperModelDownload: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    let spec: WhisperModelSpec
    let progress: (String) -> Void
    let monitor: ProcessingSession
    let completion: (Result<String, Error>) -> Void
    private let lock = NSLock()
    private var cancelled = false
    private var completed = false
    private var committed = false

    init(spec: WhisperModelSpec, monitor: ProcessingSession, progress: @escaping (String) -> Void,
         completion: @escaping (Result<String, Error>) -> Void) {
        self.spec = spec
        self.monitor = monitor
        self.progress = progress
        self.completion = completion
    }

    func cancel() {
        lock.lock(); defer { lock.unlock() }
        if !committed { cancelled = true }
    }
    private func isCancelled() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return cancelled
    }
    private func finish(_ result: Result<String, Error>) {
        lock.lock()
        guard !completed else { lock.unlock(); return }
        completed = true
        lock.unlock()
        completion(result)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        // Upstream redirects to signed HTTPS delivery URLs. Never permit HTTP.
        completionHandler(request.url?.scheme == "https" ? request : nil)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        let total = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : spec.size
        monitor.report(completed: Double(totalBytesWritten), total: Double(total))
        let received = ByteCountFormatter.string(fromByteCount: totalBytesWritten, countStyle: .file)
        progress("Downloading \(spec.name)… \(received)")
        // Bound unexpected payloads without allocating large data in memory.
        if totalBytesWritten > spec.size + spec.size / 10 { downloadTask.cancel() }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        let fm = FileManager.default
        do {
            guard !isCancelled() else { throw CancellationError() }
            guard let response = downloadTask.response as? HTTPURLResponse, (200...299).contains(response.statusCode) else {
                throw ModelManagerError("Model download failed (HTTP \((downloadTask.response as? HTTPURLResponse)?.statusCode ?? 0)).")
            }
            try WhisperModelStore.makeDirectory()
            let stage = WhisperModelStore.directory.appendingPathComponent(".hb-model-" + UUID().uuidString, isDirectory: true)
            try fm.createDirectory(at: stage, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            let file = stage.appendingPathComponent(spec.fileName)
            // Delete only the exact temporary file/directory created for this task.
            defer {
                if fm.fileExists(atPath: file.path) { try? fm.removeItem(at: file) }
                try? fm.removeItem(at: stage)
            }
            try fm.copyItem(at: location, to: file)
            monitor.begin("Verifying model SHA-256 checksum")
            progress("Verifying SHA-256 checksum…")
            try WhisperModelStore.verify(file, spec: spec, isCancelled: { self.isCancelled() })
            let target = WhisperModelStore.directory.appendingPathComponent(spec.fileName)
            lock.lock()
            do {
                defer { lock.unlock() }
                guard !cancelled else { throw CancellationError() }
                guard !fm.fileExists(atPath: target.path),
                      (try? fm.destinationOfSymbolicLink(atPath: target.path)) == nil else {
                    throw ModelManagerError("A model already exists at the destination. It was not overwritten. Choose or verify the existing model.")
                }
                try fm.moveItem(at: file, to: target)
                committed = true
            }
            finish(.success(target.path))
        } catch { finish(.failure(error)) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error { finish(.failure(error)) }
        else { finish(.failure(ModelManagerError("Download ended without a verified file."))) }
    }
}

@MainActor
final class WhisperManagerState: ObservableObject {
    @Published var selected = WhisperModelStore.recommended().id
    @Published var advancedExpanded = false
    @Published var running = false { didSet { if !running { processing = nil } } }
    @Published private(set) var processing: ProcessingSession?
    @Published var message = ""
    @Published var activePath: String?
    @Published var detected: [String: String] = [:]
    @Published var freeBytes: Int64?
    @Published var verifiedIDs: Set<String> = []
    private var session: URLSession?
    private var downloadTask: URLSessionDownloadTask?
    private var delegate: WhisperModelDownload?
    private var generation: UUID?

    var selectedSpec: WhisperModelSpec {
        WhisperModelSpec.catalog.first(where: { $0.id == selected }) ?? WhisperModelStore.recommended()
    }
    func scan() {
        activePath = VideoModel.localWhisperModel()
        detected = Dictionary(uniqueKeysWithValues: WhisperModelSpec.catalog.compactMap { spec in
            WhisperModelStore.detectedPath(spec).map { (spec.id, $0) }
        })
        freeBytes = WhisperModelStore.diskFree()
    }
    func useAutomatic(model: VideoModel) {
        guard !running else { return }
        model.resetWhisperModel()
        scan()
        message = activePath == nil ? "No appropriate model detected. Install the recommended model above." : "Automatic selection enabled."
    }
    func selectManual(model: VideoModel) {
        guard !running else { return }
        model.chooseWhisperModel()
        scan()
        message = "Current model: " + (activePath.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "None")
    }

    private func activate(_ path: String, spec: WhisperModelSpec, model: VideoModel) {
        UserDefaults.standard.set(path, forKey: "whisperModelPath")
        verifiedIDs.insert(spec.id)
        model.refreshWhisper()
        scan()
        message = "\(spec.name) verified and selected."
        if model.status == "Install a Whisper model in Settings." { model.status = "Ready to download" }
    }

    func useOrInstall(model: VideoModel, onVerified: @escaping @MainActor () -> Void) {
        guard !running, !model.busy else { return }
        let spec = selectedSpec
        if let path = detected[spec.id] {
            running = true; message = "Verifying existing model…"
            processing = ProcessingSession("Verifying existing model SHA-256")
            Task {
                let result = await Task.detached { () -> Result<String, Error> in
                    do {
                        try WhisperModelStore.verify(URL(fileURLWithPath: path), spec: spec)
                        return .success(path)
                    } catch { return .failure(error) }
                }.value
                switch result {
                case .success(let verified):
                    activate(verified, spec: spec, model: model)
                    running = false
                    onVerified()
                case .failure(let error):
                    message = error.localizedDescription
                    running = false
                }
            }
            return
        }
        let target = WhisperModelStore.directory.appendingPathComponent(spec.fileName)
        guard !FileManager.default.fileExists(atPath: target.path),
              (try? FileManager.default.destinationOfSymbolicLink(atPath: target.path)) == nil else {
            message = "An unrecognized model file already exists at this location. It has been preserved. Use Advanced Options > Use an Existing Model File or choose another model."
            return
        }
        guard let free = WhisperModelStore.diskFree(), free >= WhisperModelStore.requiredFree(spec) else {
            message = "Not enough confirmed free disk space for installation. Choose a smaller model or free space yourself. No files were removed."
            return
        }
        let alert = NSAlert()
        alert.messageText = "Install Whisper \(spec.name)?"
        alert.informativeText = "Download approximately \(spec.sizeLabel) from the pinned whisper.cpp model repository on Hugging Face, verify SHA-256, and select it for local transcription. Existing models and recordings will not be changed." +
            (WhisperModelStore.ramGiB < spec.minimumGiB ? "\n\nThis model exceeds our conservative RAM recommendation for your computer and may run slowly." : "")
        alert.addButton(withTitle: "Download & Install")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        running = true; message = "Connecting to model repository…"
        let monitor = ProcessingSession("Downloading selected Whisper model")
        processing = monitor
        let generation = UUID()
        self.generation = generation
        let delegate = WhisperModelDownload(spec: spec, monitor: monitor, progress: { [weak self] text in
            Task { @MainActor in
                guard let self, self.running, self.generation == generation else { return }
                self.message = text
            }
        }, completion: { [weak self, weak model] result in
            Task { @MainActor in
                guard let self, self.generation == generation else { return }
                self.generation = nil
                self.session?.finishTasksAndInvalidate()
                self.session = nil; self.delegate = nil; self.downloadTask = nil
                self.running = false
                switch result {
                case .success(let path):
                    if let model { self.activate(path, spec: spec, model: model) }
                    else { self.scan() }
                case .failure(let error):
                    self.scan()
                    self.message = (error is CancellationError || (error as NSError).code == NSURLErrorCancelled)
                        ? "Download cancelled or interrupted. Existing models are unchanged."
                        : "Installation failed: " + error.localizedDescription
                }
            }
        })
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 90
        config.timeoutIntervalForResource = 7_200
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: queue)
        let task = session.downloadTask(with: spec.url)
        self.delegate = delegate; self.session = session; self.downloadTask = task
        task.resume()
    }

    var canCancel: Bool { downloadTask != nil }
    func cancelDownload() {
        delegate?.cancel()
        downloadTask?.cancel()
        message = "Cancelling…"
    }
}

// Independent native window: settings is dismissed before opening and restored
// on close. Main-window processing actions are suspended while this window is open.
@MainActor
final class WhisperModelWindowPresenter: NSObject, ObservableObject, NSWindowDelegate {
    @Published private(set) var isPresented = false
    private var window: NSWindow?
    private weak var manager: WhisperManagerState?
    private var onClosed: (() -> Void)?
    private weak var owner: NSWindow?
    private var ownerCloseWasEnabled: Bool?

    func show(model: VideoModel, manager: WhisperManagerState, onClosed: @escaping () -> Void) {
        if let existing = window {
            if existing.isMiniaturized { existing.deminiaturize(nil) }
            fitToVisibleScreen(existing)
            existing.makeKeyAndOrderFront(nil)
            return
        }
        guard !manager.running, !model.busy else { return }
        let owner = NSApp.keyWindow ?? NSApp.mainWindow
        self.owner = owner
        if let closeButton = owner?.standardWindowButton(.closeButton) {
            ownerCloseWasEnabled = closeButton.isEnabled
            closeButton.isEnabled = false
        }
        self.manager = manager
        self.onClosed = onClosed
        let available = owner?.screen?.visibleFrame ?? NSScreen.main?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 960, height: 740)
        let size = NSSize(width: min(570, max(1, available.width - 40)),
                          height: min(680, max(1, available.height - 80)))
        let panel = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable],
                             backing: .buffered, defer: false)
        panel.title = "Whisper Transcription Model Manager"
        panel.isReleasedWhenClosed = false
        panel.isMovable = true
        panel.tabbingMode = .disallowed
        panel.delegate = self
        let hosting = NSHostingController(rootView: WhisperModelManagerView(
            model: model, manager: manager, onClose: { [weak self] in self?.close() }))
        hosting.sizingOptions = []
        panel.contentViewController = hosting
        panel.setContentSize(size)
        panel.setFrameOrigin(NSPoint(x: available.midX - panel.frame.width / 2,
                                     y: available.midY - panel.frame.height / 2))
        fitToVisibleScreen(panel)
        window = panel
        isPresented = true
        NotificationCenter.default.addObserver(self, selector: #selector(screenParametersChanged(_:)),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        panel.makeKeyAndOrderFront(nil)
    }

    // Refit an already-open manager when the guest or external display shrinks.
    // Bound the entire frame (including native title bar) to the current work area.
    private func fitToVisibleScreen(_ panel: NSWindow) {
        guard let available = panel.screen?.visibleFrame ?? NSScreen.main?.visibleFrame else { return }
        let limit = WhisperWindowLayout.limit(in: available)
        let contentLimit = panel.contentRect(forFrameRect: limit).size
        panel.contentMinSize = NSSize(width: min(390, max(1, contentLimit.width)),
                                      height: min(240, max(1, contentLimit.height)))
        let frame = WhisperWindowLayout.fit(panel.frame, in: limit)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
    }

    @objc private func screenParametersChanged(_ notification: Notification) {
        if let window { fitToVisibleScreen(window) }
    }

    func windowDidChangeScreen(_ notification: Notification) {
        if let window { fitToVisibleScreen(window) }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool { manager?.running != true }

    func close() {
        guard manager?.running != true else { return }
        window?.performClose(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow, closing === window else { return }
        NotificationCenter.default.removeObserver(self, name: NSApplication.didChangeScreenParametersNotification, object: nil)
        window = nil
        manager = nil
        isPresented = false
        let callback = onClosed
        onClosed = nil
        let parent = owner
        if let wasEnabled = ownerCloseWasEnabled {
            parent?.standardWindowButton(.closeButton)?.isEnabled = wasEnabled
        }
        ownerCloseWasEnabled = nil
        owner = nil
        // Restore Settings only after AppKit has completed the native close.
        Task { @MainActor in
            parent?.makeKeyAndOrderFront(nil)
            callback?()
        }
    }
}

// No shell commands, Homebrew changes, or uploads of user data.
@MainActor
struct WhisperModelManagerView: View {
    @ObservedObject var model: VideoModel
    @ObservedObject var manager: WhisperManagerState
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 13) {
                    Text(WhisperModelStore.hardwareLabel).font(.subheadline)
                    if let free = manager.freeBytes {
                        Text("Available disk space: " + ByteCountFormatter.string(fromByteCount: free, countStyle: .file))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Text("Active: " + (manager.activePath.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "No model selected"))
                        .font(.subheadline).bold()
                    Text(model.whisperReadiness).font(.caption).foregroundStyle(.secondary)
                    Divider()
                    let recommendation = WhisperModelStore.recommended()
                    Text("Recommended: " + recommendation.name).font(.headline)
                    Text("Choose a model. Transcription runs locally; downloads require approval.")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach(WhisperModelSpec.catalog.reversed()) { spec in
                        Button {
                            manager.selected = spec.id
                        } label: {
                            HStack(alignment: .center, spacing: 9) {
                                Image(systemName: manager.selected == spec.id ? "largecircle.fill.circle" : "circle")
                                    .foregroundStyle(manager.selected == spec.id ? Color.accentColor : Color.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(spec.name).font(.subheadline.bold())
                                        if spec.id == recommendation.id {
                                            Text("Recommended").font(.caption2).foregroundStyle(Color.accentColor)
                                        }
                                    }
                                    Text(spec.purpose).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(spec.sizeLabel).font(.caption)
                                    Text(manager.verifiedIDs.contains(spec.id) ? "Verified" :
                                        (manager.detected[spec.id] != nil ? "Detected" : "Not installed"))
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }.buttonStyle(.plain).disabled(manager.running)
                    }
                    Divider()
                    if manager.running {
                        if let monitor = manager.processing { ProcessingProgressView(session: monitor) }
                    }
                    if !manager.message.isEmpty {
                        Text(manager.message).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                    }
                    DisclosureGroup("Advanced Options", isExpanded: $manager.advancedExpanded) {
                        VStack(alignment: .leading, spacing: 8) {
                            Button("Automatically Select Installed Model") { manager.useAutomatic(model: model) }
                            Text("Use automatic discovery of an installed model appropriate for this computer. No download.")
                                .font(.caption).foregroundStyle(.secondary)
                            Button("Use an Existing Model File…") { manager.selectManual(model: model) }
                            Text("Locate a compatible model file you already have.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.top, 6)
                    }.disabled(manager.running || model.busy)
                }
                .padding(.leading, 20).padding(.trailing, 28).padding(.vertical, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            VStack(spacing: 10) {
                Button {
                    manager.useOrInstall(model: model, onVerified: { onClose() })
                } label: {
                    Label(manager.detected[manager.selected] != nil ? "Verify & Use Model" : "Download & Install Selected Model",
                          systemImage: manager.detected[manager.selected] != nil ? "checkmark.circle" : "arrow.down.circle")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).disabled(manager.running || model.busy)
                HStack {
                    if manager.running && manager.canCancel {
                        Button("Cancel Download") { manager.cancelDownload() }
                    }
                    Spacer()
                    Button("Close") { model.refreshWhisper(); onClose() }
                        .keyboardShortcut(.cancelAction).disabled(manager.running)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
            .background(.regularMaterial)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { manager.advancedExpanded = false; manager.scan() }
    }
}
