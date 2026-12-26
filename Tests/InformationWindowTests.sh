#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Source-policy tests. Actual window interaction requires the Mac GUI.
grep -Fq 'case about, instructions, installation, credits, dependencies, feedback' main.swift
grep -Fq 'final class InformationWindowPresenter: NSObject, ObservableObject, NSWindowDelegate' main.swift
grep -Fq 'private var windows: [HelpPage: NSWindow] = [:]' main.swift
grep -Fq 'if let existing = windows[page]' main.swift
grep -Fq 'existing.deminiaturize(nil)' main.swift
grep -Fq 'existing.makeKeyAndOrderFront(nil)' main.swift
grep -Fq 'styleMask: [.titled, .closable, .miniaturizable, .resizable]' main.swift
grep -Fq 'information.isReleasedWhenClosed = false' main.swift
grep -Fq 'information.isMovable = true' main.swift
grep -Fq 'information.delegate = self' main.swift
grep -Fq 'hosting.sizingOptions = []' main.swift
grep -Fq 'information.contentMinSize = NSSize(' main.swift
grep -Fq 'information.setFrameOrigin(NSPoint(' main.swift
grep -Fq 'windows.removeValue(forKey: page)?.close()' main.swift
grep -Fq 'func windowWillClose(_ notification: Notification)' main.swift
grep -Fq 'windows.removeAll()' main.swift
grep -Fq 'case .about: AboutDownloaderView(onClose: onClose, onOpen: onOpen)' main.swift
grep -Fq 'case .dependencies: DependenciesView(onClose: onClose)' main.swift
grep -Fq 'case .feedback: FeedbackChooserView(onClose: onClose)' main.swift
grep -Fq 'case .localTranscriptionHowItWorks: LocalTranscriptionHelpView(onClose: onClose)' main.swift
grep -Fq 'case .urlVideoHowItWorks: URLVideoHelpView(onClose: onClose)' main.swift
for needle in 'case .video: return .screenCaptureHowItWorks' 'case .audio: return .systemAudioHowItWorks' 'case .screenshot: return .screenshotHowItWorks' 'case .screenCaptureHowItWorks: CaptureActionHelpView(kind: .screenVideo, onClose: onClose)' 'case .systemAudioHowItWorks: CaptureActionHelpView(kind: .systemAudio, onClose: onClose)' 'case .screenshotHowItWorks: CaptureActionHelpView(kind: .screenshot, onClose: onClose)'; do
    grep -Fq "$needle" main.swift
done
grep -A8 -F 'if let page = captureHelpPage {' main.swift | grep -Fq '.disabled(appBusy)'
grep -A8 -F 'if let page = captureHelpPage {' main.swift | grep -Fq 'openInformation(page)'
grep -Fq 'case .localVisual: return .visualHowItWorks' main.swift
grep -Fq 'showHowItWorks: presentation.batchMode || activeAction != .localVisual' main.swift
grep -A6 -F 'if showHowItWorks {' VisualKnowledgeView.swift | grep -Fq 'Button(action: onHowItWorks)'
action_source=$(awk '/private var actions: some View/{f=1} /private var donation: some View/{f=0} f' main.swift)
grep -Fq 'if let page = captureHelpPage {' <<< "$action_source"
grep -Fq 'Label("How It Works", systemImage: "info.circle")' <<< "$action_source"
capture_help=$(awk '/enum CaptureHelpKind/{f=1} f' ProcessingProgressView.swift)
for needle in 'ScrollView {' '.padding(.trailing, 28)' '.keyboardShortcut(.cancelAction)' 'Apple ScreenCaptureKit' 'Stop Capture' 'Core Audio' 'audio-original.caf' 'Generate transcript (speech)' 'Logos, Graphics & Illustrations' 'Photos, People & Objects' 'Automatically copy screen shot to clipboard' 'existing clipboard is left untouched' '24 million pixels' 'No video, audio or transcript is generated'; do
    grep -Fq "$needle" <<< "$capture_help"
done
grep -A8 -F 'if activeAction == .download {' main.swift | grep -Fq 'openInformation(.urlVideoHowItWorks)'
grep -A8 -F 'if activeAction == .download {' main.swift | grep -Fq '.disabled(appBusy)'
url_help=$(awk '/struct URLVideoHelpView: View/{f=1} /enum CaptureHelpKind/{f=0} f' ProcessingProgressView.swift)
for needle in 'ScrollView {' '.padding(.trailing, 28)' '.keyboardShortcut(.cancelAction)' 'yt-dlp' 'FFprobe' 'English source captions' 'local Whisper' 'video.mp4' 'source-url.txt' 'Automatically Run Step 3 after video is harvested' 'Internet access is required' 'Do not bypass'; do
    grep -Fq "$needle" <<< "$url_help"
done
grep -A8 -F 'if activeAction == .local {' main.swift | grep -Fq 'openInformation(.localTranscriptionHowItWorks)'
grep -A8 -F 'if activeAction == .local {' main.swift | grep -Fq '.disabled(appBusy)'
local_help=$(awk '/struct LocalTranscriptionHelpView: View/{f=1} /struct URLVideoHelpView: View/{f=0} f' ProcessingProgressView.swift)
for needle in 'ScrollView {' '.padding(.trailing, 28)' '.keyboardShortcut(.cancelAction)' '16 kHz mono WAV' 'Markdown transcript (.md)' 'MP3 (.mp3)' 'MPEG-4 (.mp4)' 'not a hard-coded format whitelist' 'Accuracy is not guaranteed' 'without overwriting'; do
    grep -Fq "$needle" <<< "$local_help"
done
grep -Fq 'case .instructions, .installation, .credits:' main.swift
grep -Fq 'BundledHelpView(page: page, onClose: onClose)' main.swift
grep -Fq 'Button("About") { openInformation(.about) }' main.swift
grep -Fq 'Button("Instructions") { openInformation(.instructions) }' main.swift
grep -Fq 'Button { onOpen(page) } label:' main.swift
grep -Fq 'Button("Software & Dependencies") { onOpenHelp(.dependencies) }' main.swift
grep -Fq 'Button("Setup & Installation") { onOpenHelp(.installation) }' main.swift
grep -Fq 'presentation.pendingInformationPage = page' main.swift
grep -Fq '.sheet(item: $presentation.panel, onDismiss: {' main.swift
grep -Fq 'openInformation(page)' main.swift
grep -Fq 'informationWindows.closeAll()' main.swift
grep -Fq '.onReceive(model.$busy) { if $0 { closeAuxiliaryWindows() } }' main.swift
grep -Fq '.onReceive(creatorLibrary.$busy) { if $0 { closeAuxiliaryWindows() } }' main.swift
grep -Fq '.onReceive(creatorLibrary.$paused) { if $0 { closeAuxiliaryWindows() } }' main.swift
grep -Fq '.onReceive(visualKnowledge.$busy) { if $0 { closeAuxiliaryWindows() } }' main.swift
grep -Fq '.onReceive(presentation.$panel) { if $0 != nil { closeAuxiliaryWindows() } }' main.swift
grep -Fq '.onDisappear { closeAuxiliaryWindows() }' main.swift
! grep -Eq 'HelpSheet|HelpPresentation|presentation\.panel = \.(about|instructions|dependencies|installation)' main.swift
help_source=$(awk '/struct BundledHelpView: View/{f=1} /struct DownloaderSettingsView: View/{f=0} f' main.swift)
dependencies_source=$(awk '/struct DependenciesView: View/{f=1} /^enum MainPanel/{f=0} f' main.swift)
for source in "$help_source" "$dependencies_source"; do
    grep -Fq 'ScrollView {' <<< "$source"
    grep -Fq '.padding(.trailing, 28)' <<< "$source"
    grep -Fq '.keyboardShortcut(.cancelAction)' <<< "$source" || grep -Fq 'HarvesterBrandHeader(onClose: onClose)' <<< "$source"
    ! grep -Eq '\.frame\((height: min\(|width: 570|height: 215)|@Environment\(\\.dismiss\)|\.sheet\(' <<< "$source"
done
test "$(grep -Fc 'ScrollView {' <<< "$dependencies_source")" = 1
grep -Fq 'let stacked = viewport.size.width < 590' <<< "$dependencies_source"
grep -Fq 'Button("Refresh") { inspector.refresh() }' <<< "$dependencies_source"
grep -Fq 'Button("Copy Install Command")' <<< "$dependencies_source"
grep -Fq 'Button("Copy Update Command")' <<< "$dependencies_source"
grep -Fq 'Link(destination: HarvesterBrand.about)' InvitationBranding.swift
echo 'Information windows, routes, sizing, cleanup, scrolling, and dependency controls checks passed.'
