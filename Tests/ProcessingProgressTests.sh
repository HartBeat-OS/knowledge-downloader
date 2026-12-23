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
grep -Fq 'session?.begin("Compressing and verifying AI Knowledge Package")' VisualKnowledgeEngine.swift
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
echo 'How It Works route, pinned stage timer and all long-processing workflow source checks passed.'
