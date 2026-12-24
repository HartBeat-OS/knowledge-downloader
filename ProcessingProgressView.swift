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
                if let saved = state.estimatedManualTimeSaved, let comparison = state.manualTimeComparison {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Image(systemName: "clock").foregroundStyle(Color.accentColor)
                        Text("Est. human time saved").font(.caption.bold())
                        Spacer(minLength: 4)
                        Text(ProcessingSnapshot.humanTime(saved)).font(.callout.bold().monospacedDigit())
                    }
                    Text("This stage only vs. " + comparison.description + " of the processed portion; excludes setup and review.")
                        .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Text("Local processing speed depends on your computer’s processor, available memory and workload. Please allow processing to finish; estimates may change.")
                    .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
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
    private func exampleRow(_ label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label).font(.callout).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Text(value).font(.callout.monospacedDigit().weight(.semibold))
                .fixedSize(horizontal: true, vertical: false)
        }
        .accessibilityElement(children: .combine)
    }

    private var samplingExample: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("Example: A one-hour presentation").font(.title3.bold()).foregroundStyle(accent)
            Text("Imagine a 60-minute, 30-fps webinar containing 40 slides.").font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            exampleRow("Original video frames (60 × 60 × 30)", value: "108,000")
            Divider()
            exampleRow("Frames examined at one per second", value: "3,600")
            Divider()
            exampleRow("Possible images saved in Intelligent mode", value: "40–80")
            Text("Illustrative output, not a guaranteed count. Actual results depend on visual changes, animation, sensitivity and OCR.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.secondary.opacity(0.07)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1))
    }

    private var timeSavingsExample: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("How much hands-on time could you save?").font(.title3.bold()).foregroundStyle(accent)
            Text("Same one-hour webinar, assuming you watch at normal speed and pause to capture 40–80 useful images manually.")
                .font(.callout).fixedSize(horizontal: false, vertical: true)
            exampleRow("Manual: watch the video", value: "60 min")
            exampleRow("Manual: capture and save (5 sec/image)", value: "3–7 min")
            exampleRow("Total manual hands-on time", value: "63–67 min")
            Divider()
            exampleRow("Knowledge Harvester: choose video and settings", value: "2 min")
            exampleRow("Review the automatically selected images", value: "5 min")
            exampleRow("Total automated-workflow hands-on time", value: "7 min")
            Divider()
            Text("Potential savings: about 56–60 minutes of hands-on time (≈89–90%)")
                .font(.headline).foregroundStyle(accent).fixedSize(horizontal: false, vertical: true)
            Text("Illustrative assumptions, not a measured benchmark or a promised processing speed. Your computer processes locally and unattended; elapsed processing time is separate, varies with hardware, video, OCR and transcription settings, and may require more review. The processing panel reports actual elapsed time and measured stage estimates when available. During visual analysis or transcription, it estimates human time saved by comparing the processed portion at normal playback speed with elapsed stage time; this is not measured labor and is not added across stages.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 9).fill(accent.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(accent.opacity(0.35), lineWidth: 1))
    }

    private var arrow: some View {
        Image(systemName: "arrow.down").foregroundStyle(accent).frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("How Intelligent Video Frame Extraction Works").font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { onClose() }.keyboardShortcut(.cancelAction).fixedSize()
            }
            Divider()
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Go Beyond Prompting.").font(.title2.bold()).foregroundStyle(accent)
                        Text("Feed Your AI with Visual Knowledge.").font(.title3.bold())
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Many AI models cannot directly analyze video files; even video-capable models may have limits on duration, file size, context and token usage. Knowledge Harvester uses your local computer’s processing power and memory to extract visual knowledge from supported videos locally, without consuming AI provider tokens during extraction.")
                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                        Text("Give your AI more than a prompt").font(.headline).foregroundStyle(accent)
                        step("Your prompt or instructions", detail: "Tell your AI what you want to learn, create or accomplish.", icon: "text.bubble")
                        step("Timestamped transcript, when speech is available", detail: "Include spoken context from a locally generated or existing transcript.", icon: "doc.text")
                        step("Extracted slides, charts, diagrams and images", detail: "Add visual evidence from the same video to a multimodal AI that accepts images. Text-only models can use the transcript but cannot interpret images directly.", icon: "photo.on.rectangle")
                        Text("Richer context. Better-informed AI output.").font(.headline).foregroundStyle(accent)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("No audio? No problem.").font(.headline)
                        Text("Especially useful for silent reels, slide-only videos, screen demonstrations and visual presentations. Even without speech to transcribe, the selected images can provide knowledge your AI would otherwise miss.")
                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                        step("One ZIP. All your harvested frames.", detail: "With Create AI Knowledge Package ZIP enabled, every saved video frame is included as a numbered, timestamped JPEG in one AI-Knowledge-Package.zip per video. Available transcripts and timestamped subtitle cues are included as Markdown (.md), along with any source description, hashtags.txt, source-url.txt and a Markdown index linking each image to its video timestamp. Original video and audio, raw SRT subtitles and internal JSON are excluded; original files remain available locally. Instead of managing many separate images, you have one organized package ready to feed your AI. Upload the ZIP if your AI supports it, or unzip it and attach the relevant files within your AI’s limits. Your chosen JPEG or PNG images remain available individually in your local library.", icon: "archivebox")
                        Text("Extract once, reuse your knowledge. Sending that material to an external AI may still consume tokens or incur charges. Output quality and token savings depend on the material, your prompt and model; improvement is not guaranteed.")
                            .font(.callout).fixedSize(horizontal: false, vertical: true)
                        Text("Good Input = Good Output.").font(.headline).foregroundStyle(accent)
                        Text("Harvest. Extract. Organize Knowledge. Empower Your AI.").font(.callout.bold())
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 9).fill(accent.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(accent.opacity(0.35), lineWidth: 1))
                    Divider()
                    step("Run Step 3 automatically or choose local videos", detail: "Step 3 appears only for video-producing actions, video-output batches or Local Video — Intelligent Frame Extraction. Enable the remembered, initially off checkbox in Step 2 to run extraction after each successfully saved video using your saved settings. Existing transcripts and cues are reused without a second transcription; when only a plain transcript is available, timestamped cues may be absent. Failed or cancelled acquisitions do not launch Step 3. Batch Pause/Stop waits for the current item, including extraction. If extraction fails, your original media stays saved.", icon: "arrow.triangle.branch")
                    Text("Direct video frame extraction — not screen capture").font(.headline)
                    Text("Choose a downloaded, recorded or existing local video. Nothing needs to play on your display; the original file remains unchanged.")
                        .fixedSize(horizontal: false, vertical: true)
                    step("One sample per second is not one saved image per second", detail: "Intelligent and Hybrid examine a video frame each second in memory, at up to 960 × 540 resolution. Only selected frames are exported, at up to 1920 × 1080. Intelligent mode is designed to harvest knowledge, not thousands of redundant images.", icon: "checkmark.circle")
                    step("Accuracy notice", detail: "Frame extraction is selective and approximate. Some frames, slides or important details may be missed; 100% capture is not guaranteed. Verify important information against the original video before relying on the extracted results.", icon: "exclamationmark.triangle")
                    step("Original video file", detail: "Downloaded, recorded or existing local video.", icon: "film")
                    arrow
                    step("Apple AVFoundation", detail: "Decodes video frames directly. Intelligent and Hybrid examine one frame per second in memory, without capturing your desktop or saving every sample.", icon: "film.stack")
                    arrow
                    step("HartBeat OS visual analysis + Apple Vision OCR", detail: "Our algorithm compares grayscale visual fingerprints and, when enabled, Apple Vision recognizes text changes on-device. No cloud or vision LLM is needed.", icon: "viewfinder")
                    arrow
                    step("HartBeat OS Intelligent Frame Selector", detail: "Saves the first frame and qualifying stable visual or text changes. It compares frames against the last saved frame and checks stability against the previous sample. Fixed Interval uses scheduled snapshots; Hybrid also saves scheduled snapshots even if no change qualifies.", icon: "photo.on.rectangle.angled")
                    arrow
                    step("JPEG / PNG + optional transcript + AI Knowledge ZIP", detail: "Images are timestamped and saved at up to 1920 × 1080. A configured local Whisper model can generate timestamped speech transcripts. The optional ZIP bundles every saved frame as JPEG with available transcripts, source information and a timestamped Markdown index. Selected PNG originals stay in your local package.", icon: "archivebox")
                    Divider()
                    samplingExample
                    timeSavingsExample
                    Divider()
                    Text("Choose your mode").font(.title3.bold())
                    step("Intelligent", detail: "Selects qualifying stable visual/text changes. Good for presentations. Short or animated changes may be missed.", icon: "sparkles")
                    step("Fixed Interval", detail: "Saves a frame every specified number of seconds, regardless of changes.", icon: "timer")
                    step("Hybrid", detail: "Combines scheduled snapshots with intelligent visual-change detection.", icon: "square.stack")
                    Text("Choose your sensitivity").font(.title3.bold())
                    step("Major changes", detail: "More selective; usually saves fewer images. Useful for presentations with distinct slides.", icon: "slider.horizontal.3")
                    step("Balanced (recommended)", detail: "A balance between preserving useful changes and avoiding redundant images.", icon: "slider.horizontal.3")
                    step("Detailed", detail: "More sensitive to smaller changes; may save more images.", icon: "slider.horizontal.3")
                    Text("Safeguards: up to 4 hours per video and 2,000 saved snapshots per package. Extraction stops if another snapshot would exceed the limit; use Major changes or a longer Fixed Interval. Short or rapidly animated slides may be missed.")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                    Text("JPEG uses smaller lossy files (quality 85%). PNG preserves decoded image pixels without lossy recompression. OCR helps select frames; it does not export recognized text as a transcript.")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                    step("Processing speed depends on your computer", detail: "All extraction, OCR and Whisper transcription run locally. Processor performance, available memory, other running apps, video length/resolution and selected settings can affect processing time. A long-running job on slower hardware does not necessarily indicate a problem. Allow active processing to finish, and consider closing unnecessary memory-intensive apps. If you regularly need faster turnaround, consider a faster supported computer with sufficient memory. If an error appears or processing stops making progress for an unusually long time, investigate rather than assuming the hardware is the cause.", icon: "cpu")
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


/// Local-file help shares the native modeless information-window presenter.
@MainActor
struct LocalTranscriptionHelpView: View {
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme
    private var accent: Color { HarvesterBrand.accent(scheme) }

    private func panel(_ title: String, icon: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(accent)
            Text(detail).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.secondary.opacity(0.07)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1))
    }

    private var arrow: some View {
        Image(systemName: "arrow.down").foregroundStyle(accent)
            .frame(maxWidth: .infinity).accessibilityHidden(true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("How Local Media Transcription Works").font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { onClose() }.keyboardShortcut(.cancelAction).fixedSize()
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Turn existing audio and video into reusable knowledge.").font(.headline).foregroundStyle(accent)
                    Text("Choose a podcast, interview, meeting, lecture, voice memo or video already on your computer. No new download or screen recording is needed. Transcription is free and local, without sending media to an AI provider or consuming provider tokens.").font(.callout).fixedSize(horizontal: false, vertical: true)
                    panel("Original audio or video file", icon: "folder", detail: "Select one readable local media file using Local Media — Generate Transcript Only. A video must contain a decodable audio track with speech. The original file remains unchanged.")
                    arrow
                    panel("FFmpeg — prepare audio", icon: "waveform", detail: "FFmpeg reads the selected file directly and converts its audio to a temporary 16 kHz mono WAV file for Whisper. No screen capture or video playback is required.")
                    arrow
                    panel("Local Whisper AI — recognize speech", icon: "text.bubble", detail: "Your installed whisper.cpp command-line tool and selected local Whisper model turn speech into text. English-only models use English; multilingual models detect the language automatically. Temporary working files are removed after processing.")
                    arrow
                    panel("Markdown transcript (.md)", icon: "doc.text", detail: "The app creates a new Markdown transcript without overwriting existing media or transcripts. Files already in your Knowledge Library get the transcript alongside them. Other files receive a named folder under Local Media in your Knowledge Library. Finder reveals the saved transcript. This action generates text only; it does not create a frame package, audio copy or timestamped subtitle file.")
                    Divider()
                    Text("Common compatible audio and video formats").font(.title3.bold()).foregroundStyle(accent)
                    panel("Audio", icon: "waveform", detail: "MP3 (.mp3), WAV (.wav), MPEG-4 audio / Apple Voice Memos (.m4a), AAC (.aac), FLAC (.flac), Ogg (.ogg), Opus (.opus), Windows Media Audio (.wma), AIFF (.aiff), AMR (.amr).")
                    panel("Video", icon: "film", detail: "MPEG-4 (.mp4), QuickTime (.mov), AVI (.avi), Matroska (.mkv), WebM (.webm), Windows Media Video (.wmv), Flash Video (.flv), MPEG (.mpeg / .mpg), MPEG-4 Video (.m4v), 3GPP (.3gp).")
                    Text("These are common formats FFmpeg can decode, not a hard-coded format whitelist or a claim that every file has been tested. Compatibility depends on the installed FFmpeg build, internal codecs, readable audio and file integrity. Encrypted, damaged, incompatible or speech-free media may fail or produce no usable transcript.").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    panel("Requirements and processing time", icon: "clock", detail: "FFmpeg, whisper.cpp and a local Whisper model must be installed. Use Settings to check or install a Whisper model. The processing timer displays elapsed time and progress or estimated remaining time when measurable. Speed depends on media length, model, processor, available memory and workload. Let the operation finish; estimates may change.")
                    panel("Feed Your AI with Harvested Knowledge.", icon: "doc.on.doc", detail: "Instead of manually listening and typing, reuse the locally generated Markdown transcript for research, content creation, writing or your private offline Knowledge Library. If you upload the transcript to an external AI later, that provider may consume tokens or charge fees.")
                    panel("Accuracy notice", icon: "exclamationmark.triangle", detail: "Machine-generated transcripts may contain mistakes or omit speech, especially with background noise, overlapping speakers or unclear audio. Accuracy is not guaranteed. Verify important information against the original recording. Only process media you are authorized to use.")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4)
                .padding(.trailing, 28)
                .padding(.vertical, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}


/// Direct-download help documents the existing URL acquisition workflow only.
@MainActor
struct URLVideoHelpView: View {
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme
    private var accent: Color { HarvesterBrand.accent(scheme) }

    private func panel(_ title: String, icon: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(accent)
            Text(detail).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.secondary.opacity(0.07)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1))
    }

    private var arrow: some View {
        Image(systemName: "arrow.down").foregroundStyle(accent)
            .frame(maxWidth: .infinity).accessibilityHidden(true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("How URL Video + Audio + Transcript Works").font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { onClose() }.keyboardShortcut(.cancelAction).fixedSize()
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Harvest video, audio and knowledge from one authorized URL.").font(.headline).foregroundStyle(accent)
                    Text("Use a direct HTTPS link to a video you are authorized to download. The app retrieves media from the source, then processes local copies on your computer. The video does not need to play on your display.").font(.callout).fixedSize(horizontal: false, vertical: true)
                    panel("Paste a direct video URL", icon: "link", detail: "Choose URL Video + Audio + Transcript, expand Direct download setup, and paste one supported HTTPS video or post URL. The app detects the source from the link. The action becomes available when a complete HTTPS URL is entered; the source is checked when you start. It is for individual items, not playlists or creator collections.")
                    arrow
                    panel("yt-dlp — retrieve authorized media", icon: "arrow.down.circle", detail: "The open-source command-line tool requests the available media streams from the supported source. Internet access is required. YouTube also requires the configured Deno runtime and may retrieve supporting components. Media availability is determined by the source; not every URL can be downloaded.")
                    arrow
                    panel("FFmpeg and FFprobe — prepare and validate", icon: "film", detail: "FFprobe checks the actual video and audio streams. FFmpeg prepares a compatible H.264 MP4 video with AAC audio when present and separately extracts an MP3 audio file. The app validates the new media before saving it. Silent video does not produce an audio file; an audio-only source does not produce a video.")
                    arrow
                    panel("Transcript — source captions first, local Whisper if needed", icon: "text.bubble", detail: "The app first attempts available English source captions, including automatically generated captions. Usable captions become a readable Markdown transcript; retrieved SRT captions are preserved. If no usable captions are found and audio is available, FFmpeg prepares temporary 16 kHz mono WAV audio and the installed whisper.cpp model recognizes speech locally. If a transcript cannot be created, the status explains why; successfully saved media remains available.")
                    arrow
                    panel("Organized Knowledge Library", icon: "folder", detail: "Each harvested item is stored in the chosen Knowledge Library, under its platform and a video-title/ID folder. Expected output when available: video.mp4, audio.mp3, transcript.md, captions.srt (and additional caption files), source-url.txt, description.txt, hashtags.txt, media-status.txt and transcript-status.txt. Missing source metadata is not invented. The raw extractor JSON and temporary staging files do not become permanent output.")
                    Divider()
                    panel("Optional automatic Step 3", icon: "photo.on.rectangle", detail: "Check Automatically Run Step 3 after video is harvested to analyze a successfully saved video using your remembered visual extraction settings. The optional AI Knowledge Package ZIP includes Markdown and selected JPEG video frames plus available knowledge sidecars, not the original video or audio. If no video is available, visual extraction cannot run. Review Step 3 settings before starting.")
                    panel("Supported source links", icon: "globe", detail: "YouTube, Facebook, Instagram, X, TikTok, LinkedIn, Reddit and experimental Substack links are recognized. For Instagram, use a single Reel or Post link, not a profile or collection. Source changes, restricted access, regional availability, account limitations and extractor compatibility can affect success.")
                    panel("Requirements, privacy and timing", icon: "clock", detail: "Requires yt-dlp, FFmpeg and FFprobe; YouTube additionally requires Deno. If source captions are not usable, local transcription requires whisper.cpp and a configured Whisper model. Downloading contacts the source; local media conversion and speech recognition do not require cloud AI inference or AI provider tokens. Download speed depends on the connection and source; local speed depends on media length, processor, available memory and workload. The processing timer reports live elapsed time and estimates when measurable. Allow the operation to finish.")
                    panel("Access and accuracy notice", icon: "exclamationmark.triangle", detail: "Download and process only media you have permission to use. Do not bypass payment, authentication, DRM or other access controls. If direct download is unavailable, the app may offer Screen Capture only for authorized, capturable playback where permitted. Some videos or transcripts may be unavailable or incomplete. Captions and locally generated transcripts may contain errors. Verify important information against the original authorized source.")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4)
                .padding(.trailing, 28)
                .padding(.vertical, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
