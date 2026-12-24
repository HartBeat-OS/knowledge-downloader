#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
for needle in 'Label("How It Works", systemImage: "info.circle")' 'onHowItWorks'; do grep -Fq "$needle" VisualKnowledgeView.swift; done
grep -Fq 'case .visualHowItWorks: VisualExtractionHelpView(onClose: onClose)' main.swift
grep -Fq 'openInformation(.visualHowItWorks)' main.swift
grep -Fq '.safeAreaInset(edge: .top, spacing: 0)' main.swift
grep -Fq 'model.processing ?? creatorLibrary.processing ?? visualKnowledge.processing' main.swift
grep -Fq 'TimelineView(.periodic(from: .now, by: 1))' ProcessingProgressView.swift
grep -Fq 'Current stage:' ProcessingProgressView.swift
grep -Fq 'Est. stage remaining:' ProcessingProgressView.swift
grep -Fq 'Waiting for measurable progress' ProcessingProgressView.swift
grep -Fq 'session?.report(completed: Double(i), total: Double(times.count))' VisualKnowledgeEngine.swift
grep -Fq 'session?.begin("Compressing and verifying AI Knowledge Feed Package")' VisualKnowledgeEngine.swift
grep -Fq 'ProcessingSignals.download(line, into: session)' main.swift
grep -Fq 'ProcessingCommand.whisper' main.swift VisualKnowledgeEngine.swift
grep -Fq 'job.process(session: session)' main.swift
grep -Fq 'finished.process(session: session)' main.swift
grep -Fq 'session: session' Capture.swift SystemAudioCapture.swift CreatorLibraryEngine.swift
grep -Fq 'ProcessingProgressView(session: monitor)' WhisperModelManager.swift
grep -Fq 'advances >= 2' ProcessingProgress.swift
grep -Fq 'now - $0 > 30' ProcessingProgress.swift
grep -Fq '"$ROOT/Tests/ProcessingProgressTests.swift"' build-mac.sh
grep -Fq 'mv "$STAGE/processing-progress-tests" "$ROOT/build/processing-progress-tests"' build-mac.sh
for needle in 'One sample per second is not one saved image per second' '108,000' '3,600' '40–80' '63–67 min' '56–60 minutes' 'not a measured benchmark' 'Choose your sensitivity' '2,000 saved snapshots'; do
    grep -Fq "$needle" ProcessingProgressView.swift
done
grep -Fq 'Est. human time saved' ProcessingProgressView.swift
grep -Fq 'manualComparison: .viewing' VisualKnowledgeEngine.swift
grep -Fq 'manualComparison: .listening' ProcessingProgress.swift
grep -Fq 'Processing speed depends on your computer' ProcessingProgressView.swift
grep -Fq 'available memory and workload' ProcessingProgressView.swift
for f in ProcessingProgressView.swift VisualKnowledgeView.swift USER_GUIDE.md; do
    grep -Fq '100% capture is not guaranteed' "$f"
    grep -Fq 'Verify important information against the original video' "$f"
done
for needle in 'Feed Your AI with Visual Knowledge.' 'without consuming AI provider tokens during extraction' 'No audio? No problem.' 'Text-only models' 'may still consume tokens or incur charges' 'improvement is not guaranteed'; do
    grep -Fq "$needle" ProcessingProgressView.swift
done
for file in ProcessingProgressView.swift IllustratedInstructions.swift WhisperModelManager.swift main.swift Info.plist USER_GUIDE.md README.md ABOUT.md; do
    if grep -Ei 'your (own )?Mac([[:punct:][:space:]]|$)|the Mac’s processing power|a faster Apple Silicon Mac|The Mac processes locally' "$file"; then
        echo "Platform-specific product copy regressed in $file" >&2
        exit 1
    fi
done
grep -Fq 'Current release: Apple Silicon macOS.' main.swift
grep -Fq 'Apple Silicon Mac required.' README.md
grep -Fq 'Available for Apple Silicon Macs' ShareInvitationPolicy.swift
grep -Fq 'Label("Intelligent Video Frame Harvester"' VisualKnowledgeView.swift
grep -Fq 'Button("Harvest Video Frames")' VisualKnowledgeView.swift
for file in ProcessingProgressView.swift main.swift; do
    grep -Fq 'How Intelligent Video Frame Harvester Works' "$file"
done
for file in main.swift ProcessingProgressView.swift IllustratedInstructions.swift CreatorLibraryView.swift README.md USER_GUIDE.md; do
    grep -Fq 'Local Video — Intelligent Frame Harvester' "$file"
done
for file in VisualKnowledgeView.swift main.swift ProcessingProgressView.swift IllustratedInstructions.swift CreatorLibraryView.swift README.md USER_GUIDE.md ABOUT.md; do
    if grep -Eq 'Intelligent (Video Frame|Frame|Visual Knowledge) Extraction|Extract Video Frames' "$file"; then
        echo "Legacy feature label in $file" >&2
        exit 1
    fi
done
echo 'How It Works route, pinned stage timer and all long-processing workflow source checks passed.'

grep -Fq 'One ZIP. All your harvested frames.' ProcessingProgressView.swift
grep -Fq 'every saved video frame is included' ProcessingProgressView.swift
grep -Fq 'Upload the ZIP if your AI supports it' ProcessingProgressView.swift
grep -Fq 'Original video and audio, raw SRT subtitles and internal JSON are excluded' ProcessingProgressView.swift

grep -Fq 'onVideoReady(saved.appendingPathComponent("video.mp4"), destination, session)' main.swift
grep -Fq 'onVideoReady(job.folder.appendingPathComponent("video.mp4"), destination, session)' main.swift
grep -Fq 'reuseExistingTranscript: automatic' VisualKnowledgeView.swift
grep -Fq 'reuseExistingTranscript && copied.contains("transcript.md")' VisualKnowledgeEngine.swift
grep -Fq 'if mode == .video, let visualOptions, let visualDestination' CreatorLibraryView.swift
grep -Fq 'Video retained; Step 3 failed:' CreatorLibraryView.swift
grep -Fq '@AppStorage(KnowledgeAction.automaticVisualKey) private var autoVisual = false' main.swift
grep -Fq 'Toggle("Automatically Run Step 3 after video is harvested", isOn: $autoVisual)' main.swift
grep -Fq 'Toggle("Automatically Run Step 3 after each video is harvested", isOn: $autoVisual)' CreatorLibraryView.swift
grep -Fq 'Automatically Run Step 3 after video is harvested' USER_GUIDE.md
grep -Fq 'Automatically Run Step 3 after each video is harvested' USER_GUIDE.md

# Completion preference is shared across automatic, local, and batch Step 3.
grep -Fq '@AppStorage(VisualCompletionPolicy.openDestinationKey) private var openDestination = true' VisualKnowledgeView.swift
grep -Fq 'Toggle("Open destination folder after Step 3", isOn: $openDestination)' VisualKnowledgeView.swift
grep -Fq 'defaults.object(forKey: openDestinationKey) == nil || defaults.bool(forKey: openDestinationKey)' VisualKnowledgePolicy.swift
grep -Fq 'guard enabled, !cancelled, let first = outputs.first else { return nil }' VisualKnowledgePolicy.swift
grep -Fq 'guard finished, packagesSaved > 0, enabled else { return nil }' VisualKnowledgePolicy.swift
grep -Fq 'let openDestination = VisualCompletionPolicy.openDestinationEnabled()' main.swift
grep -Fq 'options: options, openDestination: openDestination, session: session)' main.swift
grep -Fq 'options: options, openDestination: openDestination)' VisualKnowledgeView.swift
grep -Fq 'cancelled: result.cancelled || Task.isCancelled, enabled: openDestination)' VisualKnowledgeView.swift
grep -Fq 'VisualBatchResult(outputs: completed, summary: summary, cancelled: cancelled)' VisualKnowledgeEngine.swift
grep -Fq 'automaticOpenDestination = automaticOptions != nil && VisualCompletionPolicy.openDestinationEnabled()' CreatorLibraryView.swift
grep -Fq 'automaticPackagesSaved += 1' CreatorLibraryView.swift
grep -Fq 'finished: state == "finished",' CreatorLibraryView.swift
grep -Fq 'if let folderToOpen, !NSWorkspace.shared.open(folderToOpen)' CreatorLibraryView.swift
grep -Fq 'Button("Show Packages") { model.reveal() }' VisualKnowledgeView.swift
if grep -Fq 'NSWorkspace' VisualKnowledgeEngine.swift; then
    echo 'Finder must only open in UI completion handlers, not in the extraction engine.' >&2
    exit 1
fi
echo 'Step 3 completion preference and dedicated Finder routing checks passed.'

# New archive filename and matching UI/help; no legacy archive filename is used by the engine.
grep -Fq 'scratch.appendingPathComponent("AI-Knowledge-Feed-Package.zip")' VisualKnowledgeEngine.swift
grep -Fq 'Toggle("Create AI Knowledge Feed Package ZIP (Markdown + JPEG)"' VisualKnowledgeView.swift
grep -Fq 'AI-Knowledge-Feed-Package.zip' ProcessingProgressView.swift
grep -Fq 'AI-Knowledge-Feed-Package.zip' USER_GUIDE.md
grep -Fq 'AI-Knowledge-Feed-Package.zip' README.md
if grep -Fq 'AI-Knowledge-Package.zip' VisualKnowledgeEngine.swift; then
    echo 'Legacy ZIP name unexpectedly used in current engine.' >&2
    exit 1
fi
echo 'New knowledge feed archive filename checks passed.'
