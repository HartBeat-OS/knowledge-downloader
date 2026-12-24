import SwiftUI
import AppKit
import UniformTypeIdentifiers

@MainActor
final class VisualKnowledgeModel: ObservableObject {
    @Published var inputs: [URL] = []
    @Published var busy = false { didSet { if !busy { processing = nil } } }
    @Published private(set) var processing: ProcessingSession?
    @Published var status = "Choose existing video files to begin."
    @Published var results: [URL] = []
    private var task: Task<Void, Never>?

    func choose() {
        guard !busy else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.movie, .video]
        panel.message = "Choose authorized existing video files (up to 20 per run)."
        guard panel.runModal() == .OK else { return }
        guard panel.urls.count <= VisualPolicy.maxInputs else { status = "Select at most 20 videos per run."; return }
        inputs = panel.urls
        results = []
        status = String(inputs.count) + (inputs.count == 1 ? " video selected." : " videos selected.")
    }
    func startAutomatic(video: URL, destination: String, options: VisualOptions, openDestination: Bool, session: ProcessingSession) {
        guard !busy else { return }
        inputs = [video]
        results = []
        start(destination: destination, options: options, openDestination: openDestination, existingSession: session, automatic: true)
    }

    func start(destination: String, options: VisualOptions, openDestination: Bool, existingSession: ProcessingSession? = nil, automatic: Bool = false) {
        guard !busy, !inputs.isEmpty, inputs.count <= VisualPolicy.maxInputs else { return }
        let library: String
        do { library = try LibraryDestination.prepare(path: destination).path }
        catch { status = "Library unavailable: " + error.localizedDescription; return }
        let files = inputs
        let model = options.timestampTranscript ? VideoModel.localWhisperModel() : nil
        busy = true; results = []
        status = "Preparing video frame harvesting…"
        let session = existingSession ?? ProcessingSession("Preparing video frame harvesting")
        processing = session
        let reporter: @Sendable (String, Double) async -> Void = { [weak self] message, fraction in
            await self?.update(status: message, progress: fraction)
        }
        task = Task.detached(priority: .userInitiated) { [weak self] in
            let result = await VisualKnowledgeEngine.processFiles(files, destination: library, options: options,
                                                                  whisperModel: model, session: session, reuseExistingTranscript: automatic, report: reporter)
            await self?.finish(result: result, automatic: automatic, openDestination: openDestination)
        }
    }
    private func update(status: String, progress: Double) {
        self.status = status
    }
    private func finish(result: VisualBatchResult, automatic: Bool, openDestination: Bool) {
        results = result.outputs
        status = result.summary
        let action = VisualCompletionPolicy.singleAction(outputs: result.outputs, automatic: automatic,
            cancelled: result.cancelled || Task.isCancelled, enabled: openDestination)
        busy = false
        task = nil
        switch action {
        case .some(.open(let folder)):
            if !NSWorkspace.shared.open(folder) {
                status += "\nPackages saved; Finder could not open the destination folder. Use Show Packages."
            }
        case .some(.reveal(let packages)):
            NSWorkspace.shared.activateFileViewerSelecting(packages)
        case .none:
            break
        }
    }
    func cancel() {
        task?.cancel()
        status = "Cancelling after the current frame harvesting or transcription step…"
    }
    func reveal() { if !results.isEmpty { NSWorkspace.shared.activateFileViewerSelecting(results) } }
}

struct VisualKnowledgeView: View {
    @ObservedObject var model: VisualKnowledgeModel
    let destination: String
    let otherBusy: Bool
    @Binding var expanded: Bool
    let showHowItWorks: Bool
    let onHowItWorks: () -> Void
    @AppStorage("ivkeMode") private var mode: VisualMode = .smart
    @AppStorage("ivkeSensitivity") private var sensitivity: VisualSensitivity = .balanced
    @AppStorage("ivkeInterval") private var interval = 10
    @AppStorage("ivkeFormat") private var format: VisualImageFormat = .jpeg
    @AppStorage("ivkeOCR") private var recognizeText = true
    @AppStorage("ivkeTimestampTranscript") private var timestampTranscript = true
    @AppStorage("ivkeZip") private var zip = true
    @AppStorage(VisualCompletionPolicy.openDestinationKey) private var openDestination = true
    private var options: VisualOptions {
        VisualOptions(mode: mode, sensitivity: sensitivity, interval: min(600, max(1, interval)),
                      format: format, recognizeText: recognizeText, timestampTranscript: timestampTranscript, zip: zip)
    }

    var body: some View {
        PanelDisclosure(number: 3, tint: .purple, isExpanded: $expanded) {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(model.inputs.isEmpty ? "Existing local videos" : model.inputs.count == 1 ? model.inputs[0].lastPathComponent : String(model.inputs.count) + " videos selected")
                            .lineLimit(1).help(model.inputs.map(\.path).joined(separator: "\n"))
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Button("Choose Videos…") { model.choose() }
                            if showHowItWorks {
                                Button(action: onHowItWorks) {
                                    Label("How It Works", systemImage: "info.circle").font(.caption)
                                }.buttonStyle(.link)
                                .help("Learn how the Intelligent Video Frame Harvester works")
                            }
                        }
                    }
                    Picker("Mode", selection: $mode) {
                        ForEach(VisualMode.allCases) { item in Text(item.rawValue).tag(item) }
                    }
                    if mode.usesChanges {
                        Picker("Sensitivity", selection: $sensitivity) {
                            ForEach(VisualSensitivity.allCases) { item in Text(item.rawValue).tag(item) }
                        }
                        Toggle("Use on-device text recognition (OCR)", isOn: $recognizeText)
                        Text("Samples visual changes every second. Stable changes are preferred. No cloud or vision LLM required.").font(.caption).foregroundStyle(.secondary)
                    }
                    Text("Accuracy notice: Frame extraction is selective and approximate. Some frames, slides or important details may be missed; 100% capture is not guaranteed. Verify important information against the original video before relying on the extracted results.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    if mode.usesInterval {
                        Stepper("Snapshot interval: " + String(options.interval) + " seconds", value: $interval, in: 1...600)
                    }
                    Picker("Image format", selection: $format) {
                        ForEach(VisualImageFormat.allCases) { item in Text(item.rawValue).tag(item) }
                    }.pickerStyle(.segmented)
                    Toggle("Generate timestamped transcript if needed (Whisper)", isOn: $timestampTranscript)
                    Text("Automatic frame harvesting reuses an available transcript instead of transcribing again; timestamps are included when available.").font(.caption).foregroundStyle(.secondary)
                    Toggle("Create AI Knowledge Feed Package ZIP (Markdown + JPEG)", isOn: $zip)
                    Text("Existing library items: a new package beside the video. Other videos: Visual Knowledge in the fixed Knowledge Library. Originals are never altered. ZIP contains only Markdown, hashtags, source URL and JPEGs.").font(.caption).foregroundStyle(.secondary)
                    Toggle("Open destination folder after Step 3", isOn: $openDestination)
                        .help("Open the completed media folder or knowledge package in Finder after harvesting; Batch Mode opens its library only when finished.")
                }.disabled(otherBusy || model.busy)
                if model.busy {
                    Button("Cancel") { model.cancel() }
                } else {
                    HStack {
                        Button("Harvest Video Frames") { model.start(destination: destination, options: options, openDestination: openDestination) }
                            .buttonStyle(.borderedProminent).tint(.purple)
                            .disabled(otherBusy || model.inputs.isEmpty)
                        Spacer()
                        if !model.results.isEmpty {
                            Button("Show Packages") { model.reveal() }
                        }
                    }
                }
                Text(model.status).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }.padding(.top, 6)
        } label: {
            HStack {
                Label("Intelligent Video Frame Harvester", systemImage: "photo.on.rectangle.angled").font(.headline)
                Spacer()
                Text(model.busy ? "Processing…" : mode.rawValue).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }

    }
}
