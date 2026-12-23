import SwiftUI

@MainActor
struct ProcessingProgressView: View {
    let session: ProcessingSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let state = session.snapshot()
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath").foregroundStyle(Color.accentColor)
                    Text(state.stage).font(.callout.bold()).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Text(ProcessingSnapshot.clock(state.elapsed)).font(.system(.callout, design: .monospaced).weight(.semibold))
                        .accessibilityLabel("Elapsed time " + ProcessingSnapshot.clock(state.elapsed))
                }
                if let item = state.item { Text(item).font(.caption).foregroundStyle(.secondary) }
                if let fraction = state.fraction {
                    ProgressView(value: fraction)
                    HStack {
                        Text("Current stage: " + String(Int(fraction * 100)) + "%").font(.caption)
                        Spacer()
                        if let remaining = state.remaining {
                            Text("Est. stage remaining: " + ProcessingSnapshot.clock(remaining)).font(.caption.monospacedDigit())
                        } else if fraction >= 1 {
                            Text("Finishing stage…").font(.caption)
                        } else {
                            Text(state.stale ? "Waiting for progress update…" : "Calculating estimate…").font(.caption)
                        }
                    }
                } else {
                    ProgressView().progressViewStyle(.linear)
                    Text("Elapsed time is live · Waiting for measurable progress").font(.caption).foregroundStyle(.secondary)
                }
                if let duration = state.mediaDuration {
                    Text("Media duration: " + ProcessingSnapshot.clock(duration)).font(.caption2).foregroundStyle(.secondary)
                }
                Text("Please allow processing to finish. Estimates may change.").font(.caption2).foregroundStyle(.secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color.accentColor.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.accentColor.opacity(0.35), lineWidth: 1))
        }
        .accessibilityElement(children: .contain)
    }
}

@MainActor
struct VisualExtractionHelpView: View {
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme
    private var accent: Color { HarvesterBrand.accent(scheme) }

    private func step(_ title: String, detail: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(accent)
            Text(detail).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.secondary.opacity(0.07)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1))
    }
    private var arrow: some View {
        Image(systemName: "arrow.down").foregroundStyle(accent).frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("How Intelligent Visual Knowledge Extraction Works").font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { onClose() }.keyboardShortcut(.cancelAction).fixedSize()
            }
            Divider()
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Direct video frame extraction — not screen capture").font(.headline)
                    Text("Choose a downloaded, recorded or existing local video. Nothing needs to play on your display; the original file remains unchanged.")
                        .fixedSize(horizontal: false, vertical: true)
                    step("Original video file", detail: "Downloaded, recorded or existing local video.", icon: "film")
                    arrow
                    step("Apple AVFoundation", detail: "Decodes video frames directly. Intelligent and Hybrid sample once per second, without capturing your desktop.", icon: "film.stack")
                    arrow
                    step("HartBeat OS visual analysis + Apple Vision OCR", detail: "Our algorithm compares grayscale visual fingerprints and, when enabled, Apple Vision recognizes text changes on-device. No cloud or vision LLM is needed.", icon: "viewfinder")
                    arrow
                    step("HartBeat OS Intelligent Frame Selector", detail: "Saves the first frame and qualifying stable changes. Fixed Interval uses scheduled snapshots; Hybrid combines both approaches.", icon: "photo.on.rectangle.angled")
                    arrow
                    step("JPEG / PNG + optional transcript + AI Knowledge ZIP", detail: "Images are timestamped and saved at up to 1920 × 1080. A configured local Whisper model can generate timestamped speech transcripts. The optional ZIP contains Markdown, source information and JPEGs; selected PNG originals stay in your local package.", icon: "archivebox")
                    Divider()
                    Text("Choose your mode").font(.title3.bold())
                    step("Intelligent", detail: "Selects qualifying stable visual/text changes. Good for presentations. Short or animated changes may be missed.", icon: "sparkles")
                    step("Fixed Interval", detail: "Saves a frame every specified number of seconds, regardless of changes.", icon: "timer")
                    step("Hybrid", detail: "Combines scheduled snapshots with intelligent visual-change detection.", icon: "square.stack")
                    Text("JPEG uses smaller lossy files (quality 85%). PNG preserves decoded image pixels without lossy recompression. OCR helps select frames; it does not export recognized text as a transcript.")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                    Text("FREE · Private · Local processing").font(.headline).foregroundStyle(accent)
                    Text("Processing progress is stage-specific. Elapsed time updates independently; an estimate is shown only when real work measurements are available.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4).padding(.trailing, 28).padding(.vertical, 4)
            }
        }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
