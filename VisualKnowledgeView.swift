import SwiftUI
import AppKit
import UniformTypeIdentifiers

@MainActor
final class VisualKnowledgeModel: ObservableObject {
    @Published var inputs: [URL] = []
    @Published var busy = false
    @Published var progress = 0.0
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
    func start(destination: String, options: VisualOptions) {
        guard !busy, !inputs.isEmpty, inputs.count <= VisualPolicy.maxInputs else { return }
        let files = inputs
        let model = options.timestampTranscript ? VideoModel.localWhisperModel() : nil
        busy = true; progress = 0; results = []
        status = "Preparing visual extraction…"
        task = Task.detached(priority: .userInitiated) { [weak self] in
            var succeeded: [URL] = [], failures: [String] = []
            for (i, file) in files.enumerated() {
                if Task.isCancelled { break }
                do {
                    let result = try await VisualKnowledgeEngine.extract(video: file, destination: destination, options: options, whisperModel: model) { [weak self] message, fraction in
                        await self?.update(status: "Video " + String(i + 1) + "/" + String(files.count) + " · " + message,
                                           progress: (Double(i) + fraction) / Double(files.count))
                    }
                    succeeded.append(result)
                } catch is CancellationError { break }
                catch { failures.append(file.lastPathComponent + ": " + error.localizedDescription) }
            }
            let cancelled = Task.isCancelled
            let summary = (cancelled ? "Cancelled. " : "Finished. ") + String(succeeded.count) + " package(s) saved, " + String(failures.count) + " failed." +
                (failures.isEmpty ? "" : "\n" + failures.joined(separator: "\n"))
            await self?.finish(results: succeeded, summary: summary)
        }
    }
    private func update(status: String, progress: Double) {
        self.status = status
        self.progress = progress
    }
    private func finish(results: [URL], summary: String) {
        self.results = results
        status = summary
        busy = false
        task = nil
    }
    func cancel() {
        task?.cancel()
        status = "Cancelling after the current extraction or transcription step…"
    }
    func reveal() { if !results.isEmpty { NSWorkspace.shared.activateFileViewerSelecting(results) } }
}

struct VisualKnowledgeView: View {
    @ObservedObject var model: VisualKnowledgeModel
    let destination: String
    let otherBusy: Bool
    @Binding var expanded: Bool
    @AppStorage("ivkeMode") private var mode: VisualMode = .smart
    @AppStorage("ivkeSensitivity") private var sensitivity: VisualSensitivity = .balanced
    @AppStorage("ivkeInterval") private var interval = 10
    @AppStorage("ivkeFormat") private var format: VisualImageFormat = .jpeg
    @AppStorage("ivkeOCR") private var recognizeText = true
    @AppStorage("ivkeTimestampTranscript") private var timestampTranscript = true
    @AppStorage("ivkeZip") private var zip = true
    private var options: VisualOptions {
        VisualOptions(mode: mode, sensitivity: sensitivity, interval: min(600, max(1, interval)),
                      format: format, recognizeText: recognizeText, timestampTranscript: timestampTranscript, zip: zip)
    }

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(model.inputs.isEmpty ? "Existing local videos" : model.inputs.count == 1 ? model.inputs[0].lastPathComponent : String(model.inputs.count) + " videos selected")
                            .lineLimit(1).help(model.inputs.map(\.path).joined(separator: "\n"))
                        Spacer()
                        Button("Choose Videos…") { model.choose() }
                    }
                    Picker("Mode", selection: $mode) {
                        ForEach(VisualMode.allCases) { item in Text(item.rawValue).tag(item) }
                    }
                    if mode.usesChanges {
                        Picker("Sensitivity", selection: $sensitivity) {
                            ForEach(VisualSensitivity.allCases) { item in Text(item.rawValue).tag(item) }
                        }
                        Toggle("Use on-device text recognition (OCR)", isOn: $recognizeText)
                        Text("Samples visual changes every second. Stable changes are preferred; short or animated slides may be missed. No cloud or vision LLM required.").font(.caption).foregroundStyle(.secondary)
                    }
                    if mode.usesInterval {
                        Stepper("Snapshot interval: " + String(options.interval) + " seconds", value: $interval, in: 1...600)
                    }
                    Picker("Image format", selection: $format) {
                        ForEach(VisualImageFormat.allCases) { item in Text(item.rawValue).tag(item) }
                    }.pickerStyle(.segmented)
                    Toggle("Generate timestamped transcript if needed (Whisper)", isOn: $timestampTranscript)
                    Toggle("Create AI Knowledge Package ZIP", isOn: $zip)
                    Text("Existing library items: a new package beside the video. Other videos: Visual Knowledge in Destination folder. Originals are never altered.").font(.caption).foregroundStyle(.secondary)
                }.disabled(otherBusy || model.busy)
                if model.busy {
                    ProgressView(value: model.progress)
                    Button("Cancel") { model.cancel() }
                } else {
                    HStack {
                        Button("Extract Visual Knowledge") { model.start(destination: destination, options: options) }
                            .buttonStyle(.borderedProminent).tint(.teal)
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
                Label("Intelligent Visual Knowledge Extraction", systemImage: "photo.on.rectangle.angled").font(.headline)
                Spacer()
                Text(model.busy ? "Processing…" : mode.rawValue).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.teal.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.teal.opacity(0.45), lineWidth: 1))
    }
}
