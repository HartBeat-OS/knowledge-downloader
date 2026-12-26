import AppKit
import SwiftUI

// All illustrations are native, accessible SwiftUI content, not rasterized text.
// They adapt to appearance and wrap within the help sheet's available width.
enum GuideIllustration: String, CaseIterable {
    case overview, capture, library, files, package
    var anchor: String { "guide-" + rawValue }
    var marker: String { "<!-- illustration:" + rawValue + " -->" }
    var title: String {
        switch self {
        case .overview: return "Overview"
        case .capture: return "Capture"
        case .library: return "Saved library"
        case .files: return "File guide"
        case .package: return "AI package"
        }
    }
}

private struct GuideTile: View {
    let icon: String
    let title: String
    let detail: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: icon).font(.subheadline.bold())
                .foregroundStyle(tint)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail).font(.caption).foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 9).fill(tint.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(tint.opacity(0.42)))
        .accessibilityElement(children: .combine)
    }
}

private struct GuideArrow: View {
    var body: some View {
        Image(systemName: "arrow.down").font(.headline).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity).accessibilityHidden(true)
    }
}

private struct GuideTreeRow: View {
    let depth: Int
    let icon: String
    let name: String
    let tint: Color
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon).foregroundStyle(tint)
                .frame(width: 17).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.system(size: 13, weight: icon == "folder" ? .semibold : .regular))
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                if let detail {
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }.padding(.leading, CGFloat(depth) * 16)
            .padding(.vertical, 3)
            .accessibilityElement(children: .combine)
    }
}

@MainActor
private final class GuideFolderPresentation: ObservableObject {
    @Published var expanded: Bool
    init(expanded: Bool) { self.expanded = expanded }
}

// Full-width toggle; no tiny disclosure-only target.
@MainActor
private struct GuideFolder<Content: View>: View {
    let title: String
    let detail: String
    @StateObject private var presentation: GuideFolderPresentation
    let content: Content

    init(_ title: String, detail: String, expanded: Bool = false, @ViewBuilder content: () -> Content) {
        self.title = title
        self.detail = detail
        _presentation = StateObject(wrappedValue: GuideFolderPresentation(expanded: expanded))
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Button {
                presentation.expanded.toggle()
            } label: {
                HStack(alignment: .center, spacing: 8) {
                    Image(systemName: presentation.expanded ? "chevron.down" : "chevron.right")
                        .font(.caption.bold()).frame(width: 10).foregroundStyle(.secondary)
                    Image(systemName: "folder.fill").foregroundStyle(Color.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.subheadline.bold()).foregroundStyle(.primary)
                        Text(detail).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }.padding(9).frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }.buttonStyle(.plain)
                .accessibilityLabel(title + ", " + detail)
                .accessibilityValue(presentation.expanded ? "Expanded" : "Collapsed")
            if presentation.expanded {
                VStack(alignment: .leading, spacing: 1) { content }
                    .padding(.leading, 12).padding(.trailing, 8).padding(.bottom, 8)
            }
        }
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.055)))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.secondary.opacity(0.18)))
    }
}

@MainActor
struct IllustratedGuidePanel: View {
    let illustration: GuideIllustration

    private func folder(_ name: String, _ depth: Int, detail: String? = nil) -> some View {
        GuideTreeRow(depth: depth, icon: "folder", name: name, tint: .orange, detail: detail)
    }
    private func file(_ name: String, _ depth: Int, _ icon: String = "doc.text", _ tint: Color = .blue,
                      detail: String? = nil) -> some View {
        GuideTreeRow(depth: depth, icon: icon, name: name, tint: tint, detail: detail)
    }
    private func caption(_ message: String) -> some View {
        Text(message).font(.caption).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
    private var tiles: [GridItem] { [GridItem(.flexible(), spacing: 8, alignment: .top), GridItem(.flexible(), spacing: 8, alignment: .top)] }

    private var overview: some View {
        VStack(spacing: 7) {
            GuideTile(icon: "play.rectangle", title: "Original knowledge sources",
                      detail: "Videos · Podcasts · Tutorials · Presentations · Local media", tint: .blue)
            GuideArrow()
            GuideTile(icon: "waveform", title: "HartBeat OS Knowledge Harvester",
                      detail: "Capture authorized media, transcribe speech, extract useful visuals and retain source context when available.", tint: .green)
            GuideArrow()
            GuideTile(icon: "folder", title: "Your local knowledge library",
                      detail: "Organized files on your local computer. Optionally extract visuals from saved video and create an AI Knowledge Package.", tint: .purple)
            GuideArrow()
            GuideTile(icon: "archivebox", title: "AI Knowledge Package",
                      detail: "Timestamped snapshots, available transcript and source context; optional compact ZIP for an AI tool.", tint: .orange)
            GuideArrow()
            LazyVGrid(columns: tiles, spacing: 8) {
                GuideTile(icon: "magnifyingglass", title: "Research & analysis", detail: "Compare source claims", tint: .blue)
                GuideTile(icon: "square.and.pencil", title: "Content creation", detail: "Develop outlines and drafts", tint: .green)
                GuideTile(icon: "chart.bar", title: "Product design", detail: "Study workflows and ideas", tint: .purple)
                GuideTile(icon: "brain", title: "AI skills development", detail: "Prepare evidence for review", tint: .orange)
            }
            caption("You choose what to capture, review and share. Harvested material is evidence, not verified truth.")
        }
    }

    private var capture: some View {
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: tiles, spacing: 8) {
                GuideTile(icon: "arrow.down.circle", title: "URL download", detail: "One supported URL → Video, audio and transcript when available.", tint: .green)
                GuideTile(icon: "record.circle", title: "Screen recording", detail: "Region, display or window → video, audio and transcript. Pulsing red dot and elapsed time confirm active recording.", tint: .red)
                GuideTile(icon: "doc.text", title: "Local media", detail: "Existing audio/video → Markdown transcript.", tint: .blue)
                GuideTile(icon: "waveform", title: "System audio", detail: "Supported playback → audio, optional speech transcript.", tint: .orange)
                GuideTile(icon: "camera", title: "Screen Shot", detail: "Full screen or region → PNG, JPG and/or transparent PNG (Graphics or Photos); optional original clipboard copy.", tint: .pink)
                GuideTile(icon: "books.vertical", title: "Creator Library", detail: "Batch Mode → YouTube/TikTok libraries or local folder transcription.", tint: .green)
            }
            GuideArrow()
            GuideTile(icon: "folder", title: "One destination library",
                      detail: "Outputs are filed by source or capture type. Video frame harvesting is a separate, optional step on existing videos.", tint: .blue)
        }
    }

    private var libraryPath: String {
        let defaults = UserDefaults.standard
        let master = LibraryDestination.restoredMaster(
            saved: defaults.string(forKey: LibraryDestination.masterKey),
            legacy: defaults.string(forKey: LibraryDestination.legacyKey),
            downloads: NSHomeDirectory() + "/Downloads")
        return LibraryDestination.library(in: master).path
    }

    private var library: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Your configured library location").font(.subheadline.bold())
            Text(libraryPath).font(.system(size: 12, design: .monospaced))
                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                .padding(9).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.08)))
            folder(LibraryDestination.name, 0)
            caption("Illustrative folder tree — click any row to expand or collapse it. Folders appear as you use each feature; example names and generated files vary.")
            GuideFolder("TikTok / YouTube", detail: "Creator batch and individual URL downloads", expanded: true) {
                Group {
                    folder("TikTok", 0, detail: "Example platform")
                    folder("Example Creator", 1)
                    file("knowledge-library.md", 2, detail: "Creator transcript index")
                    file("creator-index.json", 2, "doc.badge.gearshape", .secondary)
                    file("batch-status.json", 2, "doc.badge.gearshape", .secondary)
                    file("batch-failures.json", 2, "doc.badge.gearshape", .secondary)
                    Group {
                        folder("Example Video Title", 2)
                        file("video.mp4", 3, "video", .red)
                        file("audio.mp3", 3, "waveform", .orange)
                        file("transcript.md", 3)
                        file("description.txt", 3, "doc.text", .green)
                        file("hashtags.txt", 3, "number", .green)
                        file("source-url.txt", 3, "link", .teal)
                        file("metadata.json", 3, "doc.badge.gearshape", .secondary)
                        folder("AI Knowledge Package", 3, detail: "If Step 3 is run")
                    }
                }
                folder("Video Title", 1, detail: "Single URL download; duplicate titles use (2), (3), …")
                file("video.mp4", 2, "video", .red)
                file("audio.mp3", 2, "waveform", .orange)
                file("transcript.md", 2)
                file("source-url.txt", 2, "link", .teal)
                file("source-id.txt", 2, "doc.text", .secondary, detail: "Extractor ID, when available")
                file("description.txt / hashtags.txt", 2, "doc.text", .green, detail: "When available")
                file("media-status.txt / transcript-status.txt", 2, "doc.badge.gearshape", .secondary)
            }
            GuideFolder("Other supported platforms", detail: "Facebook, Instagram, X, LinkedIn, Reddit, Substack (experimental)") {
                caption("Same single-URL structure: platform → Video Title → media, transcript and available source files. Online batch support is limited to YouTube and TikTok.")
            }
            GuideFolder("Screen Capture", detail: "Recorded video, audio and speech") {
                folder("Your recording name", 0)
                file("capture-raw.mp4", 1, "video", .red, detail: "Original when retained")
                file("video.mp4", 1, "video", .red)
                file("audio.mp3", 1, "waveform", .orange)
                file("transcript.md", 1)
                file("capture-metadata.json", 1, "doc.badge.gearshape", .secondary)
                file("source-url.txt", 1, "link", .teal)
                file("media-status.txt / transcript-status.txt", 1, "doc.badge.gearshape", .secondary)
            }
            GuideFolder("Audio Captures", detail: "Podcasts, radio and other supported system playback") {
                folder("Your recording name", 0)
                file("audio-original.caf", 1, "waveform", .orange)
                file("audio.mp3", 1, "waveform", .orange)
                file("transcript.md", 1, detail: "Only if requested and created")
                file("capture-metadata.json", 1, "doc.badge.gearshape", .secondary)
                file("media-status.txt / transcript-status.txt", 1, "doc.badge.gearshape", .secondary)
            }
            GuideFolder(LibraryDestination.screenShotsName, detail: "Still images; filenames share a unique capture stem") {
                file("Screenshot_….png", 0, "photo", .pink)
                file("Screenshot_….jpg", 0, "photo", .pink)
                file("Screenshot_…-BG-Transparent.png", 0, "photo", .pink)
                caption("Only the checked formats are saved, if successful. The stem contains the capture date and time; repeated names use (2), (3), and so on. All selected formats share that stem.")
            }
            GuideFolder("Local Media", detail: "Single-file transcription for media outside the library") {
                folder("Media filename", 0)
                file("transcript.md", 1)
                caption("For media already in the library, new transcripts are saved alongside the source, using transcript.md, transcript (2).md, and so on. Repeated external media creates Media filename (2), etc.")
            }
            GuideFolder("Local", detail: "Batch transcribe an existing local folder") {
                folder("Input folder name", 0)
                file("knowledge-library.md", 1)
                file("creator-index.json / batch-status.json / batch-failures.json", 1, "doc.badge.gearshape", .secondary)
                folder("Media filename", 1)
                file("transcript.md", 2)
                file("metadata.json", 2, "doc.badge.gearshape", .secondary)
            }
            GuideFolder("Visual Knowledge", detail: "Harvested frames from an external local video") {
                folder("Video filename", 0)
                file("knowledge-package.md", 1)
                file("snapshot-index.json", 1, "doc.badge.gearshape", .secondary)
                folder("Snapshots", 1)
                file("0001_00-00-00-000.jpg", 2, "photo", .purple)
                file("AI-Knowledge-Feed-Package.zip", 1, "archivebox", .orange, detail: "If ZIP requested")
                caption("For an existing library video.mp4, the AI Knowledge Package folder sits next to that video instead.")
            }
        }
    }

    private var files: some View {
        VStack(alignment: .leading, spacing: 5) {
            file("video.mp4", 0, "video", .red, detail: "Playable video. Review what was actually shown or said.")
            file("audio.mp3 / audio-original.caf", 0, "waveform", .orange, detail: "Listen to captured audio; CAF preserves original system-audio capture.")
            file("transcript.md", 0, detail: "Readable speech-to-text or source captions; primary text for AI research.")
            file("description.txt / description.md", 0, "doc.text", .green, detail: "Source-provided description; Markdown version appears in ZIP when available.")
            file("hashtags.txt", 0, "number", .green, detail: "Published hashtags when available; useful for topics and search.")
            file("source-url.txt", 0, "link", .teal, detail: "Original URL, when supplied; trace the material to its source.")
            file("Screenshot_….png / .jpg / -BG-Transparent.png", 0, "photo", .pink, detail: "Original or compressed still image; optional transparent foreground.")
            file("knowledge-library.md", 0, "books.vertical", .blue, detail: "Creator index with dated transcript links. Start here for a batch.")
            file("knowledge-package.md", 0, "doc.text", .purple, detail: "Visual package guide linking snapshots to actual video times.")
            file("Snapshots/ · snapshot-index.json", 0, "photo.on.rectangle", .purple, detail: "Numbered images and a machine-readable timestamp index.")
            file("transcript-timestamped.srt / .md · captions.srt", 0, "clock", .purple, detail: "Available timed speech cues; Markdown version is used in ZIP.")
            file("metadata.json / capture-metadata.json / creator-index.json", 0, "doc.badge.gearshape", .secondary, detail: "Capture details, source identity or batch records, depending on the workflow.")
            file("media-status.txt / transcript-status.txt / batch-status.json / batch-failures.json", 0, "exclamationmark.circle", .secondary, detail: "Check these if an output is missing; a file name alone does not prove success.")
            file("AI-Knowledge-Feed-Package.zip", 0, "archivebox", .orange, detail: "Optional knowledge-only export; no original video or audio.")
        }
        .padding(10).background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.055)))
    }

    private var package: some View {
        VStack(spacing: 8) {
            GuideTile(icon: "film", title: "Choose a saved video", detail: "Choose Local Video — Intelligent Frame Harvester, or enable automatic Step 3 in Direct download setup, beneath Screen Capture, or in video-output Batch Mode. Manual runs accept up to 20 input videos; 4 hours and 2,000 snapshots per video.", tint: .purple)
            GuideArrow()
            LazyVGrid(columns: tiles, spacing: 8) {
                GuideTile(icon: "photo.on.rectangle", title: "Intelligent / Fixed / Hybrid", detail: "Collect stable visual changes, interval frames, or both. Number and timestamp the snapshots.", tint: .purple)
                GuideTile(icon: "text.bubble", title: "Speech + source context", detail: "Reuse available text/cues and optionally run local Whisper for timed speech.", tint: .blue)
            }
            GuideArrow()
            HStack(alignment: .top, spacing: 8) {
                GuideTile(icon: "folder", title: "Local package", detail: "Snapshots (JPG or PNG), Markdown guide, JSON index, available source text/cues and optional ZIP. Original media stays in its original location.", tint: .blue)
                GuideTile(icon: "archivebox", title: "AI-ready ZIP", detail: "knowledge-package.md, numbered JPEGs, available transcript.md, transcript-timestamped.md, description.md, hashtags.txt and source-url.txt.", tint: .orange)
            }
            caption("No MP3, MP4, raw JSON or SRT in the ZIP. Contents are verified before saving; available text differs by source.")
            GuideArrow()
            GuideTile(icon: "checkmark.shield", title: "Review, then use with your AI", detail: "Open the completed folder automatically using the remembered Step 3 checkbox, or use Show Packages. Unzip if needed. Give supported files to your chosen AI tool, ask it to cite source and timestamps, and verify findings against the original. Nothing is uploaded automatically.", tint: .green)
        }
    }

    var body: some View {
        Group {
            switch illustration {
            case .overview: overview
            case .capture: capture
            case .library: library
            case .files: files
            case .package: package
            }
        }
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
