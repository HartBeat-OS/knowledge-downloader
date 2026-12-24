import SwiftUI
import AppKit

@MainActor
final class CreatorLibraryModel: ObservableObject {
    @Published var expanded = false
    @Published var previewExpanded = false
    @Published var platform: CreatorPlatform = .youtube
    @Published var source = ""
    @Published var order: CreatorOrder = .newest
    @Published var scope: CreatorScope = .ten
    @Published var output: CreatorOutput = .video
    @Published var authorized = false
    @Published private(set) var busy = false { didSet { if !busy { processing = nil } } }
    @Published private(set) var processing: ProcessingSession?
    @Published private(set) var scanning = false
    @Published private(set) var scan: CreatorScan?
    @Published var selected = Set<String>()
    @Published private(set) var rows: [CreatorItem] = []
    @Published private(set) var completed = 0
    @Published private(set) var skipped = 0
    @Published private(set) var failures: [String: String] = [:]
    @Published private(set) var pending: [CreatorItem] = []
    @Published private(set) var pauseRequested = false
    @Published private(set) var stopRequested = false
    @Published private(set) var paused = false
    @Published var status = "Enter a creator URL to get started."
    private var finished = Set<String>()
    private var automaticOptions: VisualOptions?
    private var automaticDestination: String?
    private var automaticOpenDestination = false
    private var automaticPackagesSaved = 0

    var local: Bool { platform == .local }
    var canScan: Bool {
        guard !busy, !paused, platform.supported else { return false }
        return local ? !source.isEmpty : authorized && CreatorPolicy.remoteURL(source, platform: platform) != nil
    }
    func choosePlatform(_ value: CreatorPlatform) {
        guard value != platform else { return }
        platform = value; source = ""; invalidate()
    }
    func enterSource(_ value: String) {
        if let detected = CreatorPolicy.detectPlatform(value), detected != platform { platform = detected }
        source = value; invalidate()
    }
    var format: CreatorOutput { local ? .transcript : output }
    var summary: String { [platform.rawValue, scope.rawValue, order.rawValue].joined(separator: " · ") }
    var eligible: Bool { !busy && !paused && scan != nil && authorized && !selected.subtracting(finished).isEmpty }
    var durationSummary: String {
        let items = rows.filter { selected.contains($0.id) }
        let seconds = items.compactMap(\.duration).reduce(0, +)
        let unknown = items.filter { $0.duration == nil }.count
        return String(format: "%.1f hours known", seconds / 3600) + (unknown > 0 ? " · \(unknown) unknown duration" : "")
    }
    func invalidate() {
        guard !busy else { return }
        scan = nil; rows = []; selected = []; pending = []; finished = []
        paused = false; authorized = false; completed = 0; skipped = 0; failures = [:]
        status = local ? "Choose the folder containing media to transcribe." : platform.supported ? "Enter a creator URL to get started." : "Creator batch is not available for this platform yet."
    }
    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { source = url.path; invalidate() }
    }
    func startScan(destination: String) {
        guard canScan else { return }
        let path = source, isLocal = local, mode = format, selectedPlatform = platform
        busy = true; scanning = true; scan = nil; rows = []; pending = []; selected = []; finished = []
        completed = 0; skipped = 0; failures = [:]; status = "Scanning metadata; no media downloads."
        processing = ProcessingSession("Scanning creator metadata")
        Task {
            do {
                let result = try await Task.detached(priority: .userInitiated) {
                    let library = try LibraryDestination.prepare(path: destination).path
                    if isLocal { let result = try CreatorLibraryEngine.scanLocal(path: path, destination: library)
                        try CreatorLibraryEngine.updateIndex(result)
                        return result
                    }
                    let result = try CreatorLibraryEngine.scanRemote(platform: selectedPlatform, url: path, destination: library)
                    try CreatorLibraryEngine.updateIndex(result)
                    return result
                }.value
                scan = result
                var ready: [CreatorItem] = []
                for item in CreatorPolicy.selection(result.items, order: order, scope: scope) {
                    if CreatorLibraryEngine.receipt(item, scan: result, output: mode) != nil { skipped += 1 }
                    else { ready.append(item) }
                }
                rows = ready; selected = Set(ready.map(\.id)); previewExpanded = true
                status = "\(result.discovered) reported · \(ready.count) ready · \(skipped) already complete · \(result.unavailable) unavailable in scanned items."
                if result.limited { status += " Only the first 100 source entries were inspected." }
                if !result.local { status += " Only accessible videos returned by the platform are listed." }
                if result.legacyRoot != nil { status += " Earlier downloads retained; linked in the index." }
            } catch { status = "Scan failed: " + error.localizedDescription }
            busy = false; scanning = false
        }
    }
    func requestPause() { pauseRequested = true; status = "Pausing after the current item." }
    func requestStop() {
        if paused {
            paused = false; pending = []; status = "Stopped. Completed files retained."
            if let scan { try? persist(scan, state: "stopped") }
        } else { stopRequested = true; status = "Stopping after the current item." }
    }
    private func persist(_ scan: CreatorScan, state: String) throws {
        try CreatorLibraryEngine.writeJSON(CreatorBatchState(state: state, pending: pending.map(\.id), completed: completed, failed: failures.count, skipped: skipped, updatedAt: Date()), to: scan.root.appendingPathComponent("batch-status.json"))
        try CreatorLibraryEngine.writeJSON(failures, to: scan.root.appendingPathComponent("batch-failures.json"))
    }
    func begin(autoVisual: Bool, options: VisualOptions, destination: String) {
        guard eligible else { return }
        automaticOptions = autoVisual && format == .video ? options : nil
        automaticDestination = destination
        automaticOpenDestination = automaticOptions != nil && VisualCompletionPolicy.openDestinationEnabled()
        automaticPackagesSaved = 0
        pending = rows.filter { selected.contains($0.id) && !finished.contains($0.id) }
        guard !pending.isEmpty else { return }
        run()
    }
    func resume() { guard paused, !busy, !pending.isEmpty else { return }; run() }
    private func run() {
        guard let scan, !busy, authorized else { return }
        let mode = format
        let visualOptions = automaticOptions
        let visualDestination = automaticDestination
        guard VideoModel.localWhisperModel() != nil, (try? CreatorLibraryEngine.tool("whisper-cli")) != nil else {
            status = "Select and test a Whisper model in Settings > Whisper Transcription Model Manager first."; return
        }
        busy = true; paused = false; pauseRequested = false; stopRequested = false
        let session = ProcessingSession("Preparing batch processing")
        processing = session
        let total = pending.count
        Task {
            var folderToOpen: URL?
            do {
                try persist(scan, state: "running")
                while let item = pending.first, !pauseRequested, !stopRequested {
                    status = "Processing: " + item.title
                    session.setItem("Item " + String(total - pending.count + 1) + " of " + String(total) + " in this run")
                    session.begin("Preparing batch item")
                    if CreatorLibraryEngine.receipt(item, scan: scan, output: mode) != nil {
                        skipped += 1
                    } else {
                        do {
                            let committed = try await Task.detached(priority: .userInitiated) {
                                try CreatorLibraryEngine.runItem(item, root: scan.root, output: mode, session: session)
                            }.value
                            completed += 1
                            if mode == .video, let visualOptions, let visualDestination {
                                status = "Harvesting video frames: " + item.title
                                do {
                                    _ = try await Task.detached(priority: .userInitiated) {
                                        try await VisualKnowledgeEngine.extract(video: committed.appendingPathComponent("video.mp4"),
                                            destination: visualDestination,
                                            options: visualOptions, whisperModel: VideoModel.localWhisperModel(),
                                            session: session, reuseExistingTranscript: true) { _, _ in }
                                    }.value
                                    automaticPackagesSaved += 1
                                } catch {
                                    failures[item.id] = "Video retained; Step 3 failed: " + CreatorPolicy.safeText(error.localizedDescription)
                                }
                            }
                        } catch {
                            failures[item.id] = CreatorPolicy.safeText(error.localizedDescription)
                            // Stop remote queue on any extraction/processing error rather than hammer a service.
                            if !scan.local { stopRequested = true }
                        }
                    }
                    finished.insert(item.id)
                    pending.removeFirst()
                    session.begin("Updating completed-item index")
                    try await Task.detached { try CreatorLibraryEngine.updateIndex(scan) }.value
                    try persist(scan, state: "running")
                }
                paused = pauseRequested && !stopRequested && !pending.isEmpty
                let state = stopRequested ? "stopped" : paused ? "paused" : "finished"
                try persist(scan, state: state)
                folderToOpen = VisualCompletionPolicy.batchFolder(root: scan.root, finished: state == "finished",
                    packagesSaved: automaticPackagesSaved, enabled: automaticOpenDestination)
                status = "\(state.capitalized) · \(completed) media items completed · \(skipped) skipped · \(failures.count) errors (including Step 3)."
                if !pending.isEmpty && !paused { status += " Rescan to continue remaining items." }
                if !failures.isEmpty { status += " See batch-failures.json. Completed media is retained; retry failed Step 3 with Local Video — Intelligent Frame Harvester. Other incomplete work stays in hidden staging folders." }
            } catch {
                paused = false
                status = "Batch interrupted: " + error.localizedDescription + ". Committed items are preserved; rescan before retrying."
            }
            busy = false
            pauseRequested = false; stopRequested = false
            if let folderToOpen, !NSWorkspace.shared.open(folderToOpen) {
                status += " Packages saved; Finder could not open the library. Use Open Library."
            }
        }
    }
    func openLibrary() { if let scan { NSWorkspace.shared.open(scan.root) } }
}

@MainActor
struct CreatorLibraryView: View {
    @ObservedObject var batch: CreatorLibraryModel
    let destination: String
    @Binding var autoVisual: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PanelDisclosure(number: 2, tint: .green, isExpanded: $batch.expanded) {
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Platform", selection: Binding(get: { batch.platform }, set: { batch.choosePlatform($0) })) {
                        ForEach(CreatorPlatform.allCases) { Text($0.menuLabel).tag($0) }
                    }
                    if batch.local {
                        HStack {
                            Text(batch.source.isEmpty ? "Select input audio/video folder" : batch.source)
                                .lineLimit(2).font(.caption).textSelection(.enabled)
                            Spacer()
                            Button("Choose Input Folder…") { batch.chooseFolder() }
                        }
                    } else if batch.platform.supported {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Creator URL or @handle").font(.subheadline)
                            HStack {
                                TextField(batch.platform.placeholder, text: Binding(get: { batch.source }, set: { batch.enterSource($0) }))
                                    .textFieldStyle(.roundedBorder)
                                Button("Paste") {
                                    if let value = NSPasteboard.general.string(forType: .string) { batch.enterSource(value) }
                                }
                            }
                            if !batch.source.isEmpty && CreatorPolicy.remoteURL(batch.source, platform: batch.platform) == nil {
                                Text("Enter a creator profile URL or @handle, not a single video.").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        Text("Creator profile downloads are not supported for this platform yet. Use single-file mode for individual links.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    if batch.platform.supported {
                    Picker("Processing order", selection: Binding(get: { batch.order }, set: { value in batch.order = value; batch.invalidate() })) {
                        ForEach(CreatorOrder.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Number of items", selection: Binding(get: { batch.scope }, set: { value in batch.scope = value; batch.invalidate() })) {
                        ForEach(CreatorScope.allCases) { Text($0.rawValue).tag($0) }
                    }
                    if batch.local { Text("Output: Transcript Only — original media stays untouched.").font(.caption) }
                    else {
                        Picker("Save as", selection: Binding(get: { batch.output }, set: { value in batch.output = value; batch.invalidate() })) {
                            ForEach(CreatorOutput.allCases) { Text($0.rawValue).tag($0) }
                        }
                    }
                    if batch.format == .video {
                        Toggle("Automatically Run Step 3 after each video is harvested", isOn: $autoVisual)
                    }
                    Text(batch.local ? "Existing files stay unchanged; transcripts go to Destination folder." : "Up to 100 source entries inspected; unknown dates last.").font(.caption).foregroundStyle(.secondary)
                    Toggle("I am authorized to access and process this media", isOn: $batch.authorized)
                    HStack {
                        Button(batch.local ? "Find Media Files" : "Find Creator Videos") { batch.startScan(destination: destination) }
                            .buttonStyle(.borderedProminent).disabled(!batch.canScan)
                        Spacer()
                    }
                    }
                }.padding(.top, 6).disabled(batch.busy || batch.paused)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Label("Creator Library", systemImage: "books.vertical")
                        .font(.headline)
                    Text(batch.summary).font(.caption).foregroundStyle(.secondary)
                }
            }
            if let scan = batch.scan {
                PanelDisclosure(tint: .green, isExpanded: $batch.previewExpanded) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Button("Select All") { batch.selected = Set(batch.rows.map(\.id)) }
                            Button("Clear") { batch.selected = [] }
                            Spacer()
                            Text(batch.durationSummary).font(.caption)
                        }
                        Text("Review scope before starting. Storage varies with source quality; allow room for media and temporary transcription files.").font(.caption).foregroundStyle(.secondary)
                        ScrollView {
                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(batch.rows) { item in
                                    Toggle(isOn: Binding(get: { batch.selected.contains(item.id) }, set: { value in
                                        if value { batch.selected.insert(item.id) } else { batch.selected.remove(item.id) }
                                    })) {
                                        VStack(alignment: .leading) {
                                            Text(item.title).lineLimit(2)
                                            Text(item.date ?? "Unknown date").font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }.frame(maxHeight: 150)
                    }.disabled(batch.busy || batch.paused)
                } label: {
                    Text("Review: " + scan.name + " · \(batch.selected.count) selected").lineLimit(2).font(.headline)
                }
                if !batch.busy && !batch.paused {
                    HStack {
                        Button("Start Selected Batch") { batch.begin(autoVisual: autoVisual, options: VisualOptions.saved(), destination: destination) }.disabled(!batch.eligible).buttonStyle(.borderedProminent)
                        Spacer()
                        Button("Open Library") { batch.openLibrary() }
                    }
                }
            }
            if batch.busy || batch.paused {
                HStack {
                    if batch.paused { Button("Resume") { batch.resume() } }
                    if !batch.scanning {
                        if !batch.paused { Button("Pause After Item") { batch.requestPause() }.disabled(batch.pauseRequested || batch.stopRequested) }
                        Button("Stop") { batch.requestStop() }.disabled(batch.stopRequested)
                    }
                    Spacer()
                    Text("\(batch.completed) done · \(batch.pending.count) pending").font(.caption)
                }
            }
            if batch.busy || batch.paused || batch.scan != nil || batch.status.hasPrefix("Scan failed") { Text(batch.status).font(.caption).foregroundStyle(.secondary).textSelection(.enabled) }
        }

    }
}
