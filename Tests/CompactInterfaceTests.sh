#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Check source wiring; actual mouse/keyboard behavior is a native runtime acceptance test.
if grep -nE 'DisclosureGroup\(|@AppStorage\(CreatorPolicy\.modeKey\)' main.swift CreatorLibraryView.swift VisualKnowledgeView.swift; then
    echo 'Unexpected native small-arrow disclosure or persisted batch mode.' >&2
    exit 1
fi
grep -Fq '@Published var batchMode = false' main.swift
grep -Fq 'isOn: $presentation.batchMode' main.swift
grep -Fq 'PanelDisclosure(number: 1, tint: .blue, isExpanded: $presentation.destinationExpanded)' main.swift
grep -Fq 'PanelDisclosure(number: 2, tint: .green, isExpanded: $presentation.setupExpanded)' main.swift
grep -Fq 'var showsDirectDownloadSetup: Bool { self == .download }' CompactActionPolicy.swift
grep -Fq 'var showsInlineAutomaticVisualOption: Bool { self == .video }' CompactActionPolicy.swift
grep -Fq 'setupExpanded = choice.showsDirectDownloadSetup' main.swift
grep -Fq 'setupExpanded = action.showsDirectDownloadSetup' main.swift
grep -A2 -F 'if activeAction.showsDirectDownloadSetup {' main.swift | grep -Fq 'downloadSetup'
grep -A2 -F 'if activeAction.showsInlineAutomaticVisualOption {' main.swift | grep -Fq 'automaticVisualToggle'
grep -Fq 'Text(activeAction.selectedActionCaption).font(.caption.weight(.semibold)).foregroundStyle(.primary)' main.swift
grep -Fq 'showsDirectDownloadSetup ? "Paste the video URL in Step 2, then click on the button below." : "2 > Click/tap on the button below"' CompactActionPolicy.swift
grep -Fq 'Text("Video URL")' main.swift
if grep -Fq 'Video URL (optional for Screen Capture)' main.swift || grep -Fq 'Local video setup' main.swift; then
    echo 'Obsolete shared setup remains.' >&2; exit 1
fi
test "$(grep -Fc 'Toggle("Automatically Run Step 3 after video is harvested", isOn: $autoVisual)' main.swift)" = 1
grep -A4 -F 'private var automaticVisualToggle: some View {' main.swift | grep -Fq '.disabled(appBusy)'
grep -Fq 'case .video: model.beginScreenCapture(onVideoReady: automaticHandler())' main.swift
grep -Fq 'func beginScreenCapture(sourceURL: String = "", onVideoReady: VideoReadyHandler? = nil)' main.swift
grep -Fq 'let suppliedURL = sourceURL.trimmingCharacters(in: .whitespacesAndNewlines)' main.swift
grep -Fq 'let linkField = NSTextField(string: suppliedURL)' main.swift
grep -Fq 'let linkLabel = NSTextField(labelWithString: "Source URL (optional)")' main.swift
grep -Fq 'sourceURL: cleanURL, title: recordingTitle' main.swift
if sed -n '/func beginScreenCapture(/,/func beginSystemAudioCapture(/p' main.swift | grep -Eq 'url = cleanURL|platform = source.platform|let suppliedURL = url\.'; then
    echo 'Recording attribution still uses direct-download form.' >&2; exit 1
fi
test "$(grep -Fc 'offerScreenCaptureFallback(for: link)' main.swift)" = 2
grep -Fq 'let failedURL = model.takeCaptureFallbackURL()' main.swift
grep -Fq 'model.beginScreenCapture(sourceURL: failedURL, onVideoReady: automaticHandler())' main.swift
grep -Fq 'Button("Cancel", role: .cancel) { _ = model.takeCaptureFallbackURL() }' main.swift
grep -Fq 'defer { pendingCaptureFallbackURL = nil }' main.swift
grep -Fq 'pendingCaptureFallbackURL = failedURL' main.swift
grep -A3 -F 'func download(onVideoReady:' main.swift | grep -Fq 'pendingCaptureFallbackURL = nil' 
grep -Fq 'PanelDisclosure(number: 2, tint: .green, isExpanded: $batch.expanded)' CreatorLibraryView.swift
grep -Fq 'PanelDisclosure(tint: .green, isExpanded: $batch.previewExpanded)' CreatorLibraryView.swift
grep -Fq 'PanelDisclosure(number: 3, tint: .purple, isExpanded: $expanded)' VisualKnowledgeView.swift
grep -Fq 'PanelDisclosure(tint: .orange, isExpanded: $presentation.donationExpanded)' main.swift
! grep -Fq 'PanelDisclosure(number: 4' main.swift
grep -Fq 'if showsVisualExtraction || visualKnowledge.busy' main.swift
grep -Fq 'Text("Love this FREE App?")' main.swift
grep -Fq 'Bundle.main.url(forResource: "HartBeatOS-KnowledgeHarvester", withExtension: "icns")' main.swift
grep -Fq 'Local Video — Intelligent Frame Harvester' main.swift
grep -Fq 'case .localVisual: presentation.visualExpanded = true; visualKnowledge.choose()' main.swift
grep -Fq 'isExpanded.toggle()' main.swift
grep -Fq '.contentShape(Rectangle())' main.swift
grep -Fq 'model.refreshWhisperOnLaunch()' main.swift
grep -Fq 'Bundle.main.url(forResource: "HartBeatOS-KnowledgeMultitool", withExtension: "png")' main.swift
grep -Fq 'KnowledgeMultitoolBadge()' main.swift
grep -Fq '.frame(width: 80, height: 95)' main.swift
grep -Fq '.rotationEffect(.degrees(15))' main.swift
# Correct only the bundled art's asymmetric rotated alpha bounds, not the fallback symbol.
badge_source=$(awk '/struct KnowledgeMultitoolBadge: View/{f=1} /enum HelpPage:/{f=0} f' main.swift)
grep -B1 -F '.offset(x: -12)' <<< "$badge_source" | grep -Fq '.rotationEffect(.degrees(15))'
test "$(grep -Fc '.offset(x: -12)' <<< "$badge_source")" = 1
grep -A1 -F 'Toggle("Batch Mode", isOn: $presentation.batchMode).toggleStyle(.checkbox)' main.swift | grep -Fq '.fixedSize(horizontal: true, vertical: false)' 
grep -Fq '.frame(width: 80, height: 104)' main.swift
grep -Fq 'HartBeatLogo().frame(width: 220, height: 81)' main.swift
# Give the feedback highlight its own space above the independently clickable logo.
grep -B1 -F 'FeedbackInvitationButton { openInformation(.feedback) }.disabled(appBusy)' main.swift | grep -Fq 'VStack(spacing: 8)'
grep -Fq 'All new output is saved inside this library. Parent folder is remembered.' main.swift
! grep -Fq 'The master folder is remembered.' main.swift
# The neutral entry point above the independent logo opens a local chooser,
# not a website or rating widget. About uses the same modeless window.
grep -B1 -A2 -F 'FeedbackInvitationButton { openInformation(.feedback) }.disabled(appBusy)' main.swift | grep -Fq 'HartBeatLogo().frame(width: 220, height: 81)'
grep -Fq 'static let reviewDestination = URL(string: "https://www.trustpilot.com/")!' InvitationBranding.swift
grep -Fq 'static let githubRepository = URL(string: "https://github.com/HartBeat-OS/knowledge-harvester")!' InvitationBranding.swift
grep -Fq 'static let githubIssues = URL(string: "https://github.com/HartBeat-OS/knowledge-harvester/issues")!' InvitationBranding.swift
review_source=$(awk '/struct FeedbackInvitationButton: View/{f=1} /struct FeedbackChooserView: View/{f=0} f' InvitationBranding.swift)
grep -Fq 'Button(action: onOpen)' <<< "$review_source"
grep -Fq 'ForEach(0..<5' <<< "$review_source"
grep -Fq 'Image(systemName: "star")' <<< "$review_source"
grep -Fq 'How useful is this app?' <<< "$review_source"
grep -Fq 'Share Feedback' <<< "$review_source"
grep -Fq 'No rating is displayed or submitted.' <<< "$review_source"
! grep -Eq 'Link\(|star\.fill|5\.0|App of the Year|TrustScore|URLSession|NSWorkspace|onAppear' <<< "$review_source"
chooser_source=$(awk '/struct FeedbackChooserView: View/{f=1} /struct InvitationArtwork/{f=0} f' InvitationBranding.swift)
grep -Fq 'Link(destination: destination)' <<< "$chooser_source"
grep -Fq 'option("Review on Trustpilot",' <<< "$chooser_source"
grep -Fq 'destination: HarvesterBrand.reviewDestination' <<< "$chooser_source"
grep -Fq 'option("Star on GitHub",' <<< "$chooser_source"
grep -Fq 'destination: HarvesterBrand.githubRepository' <<< "$chooser_source"
grep -Fq 'option("Report a Bug or Suggest a Feature",' <<< "$chooser_source"
grep -Fq 'destination: HarvesterBrand.githubIssues' <<< "$chooser_source"
grep -Fq 'Issues are public; omit private information.' <<< "$chooser_source"
grep -Fq 'homepage until our review profile is linked' <<< "$chooser_source"
grep -Fq 'All feedback is optional.' <<< "$chooser_source"
grep -Fq 'Button("Close") { onClose() }.keyboardShortcut(.cancelAction)' <<< "$chooser_source"
grep -Fq 'ScrollView {' <<< "$chooser_source"
grep -Fq '.padding(.trailing, 28)' <<< "$chooser_source"
! grep -Eq 'star\.fill|URLSession|NSWorkspace|onAppear|\.sheet\(' <<< "$chooser_source"
grep -Fq 'case .feedback: FeedbackChooserView(onClose: onClose)' main.swift
grep -A2 -F 'Button { onOpen(.feedback) }' main.swift | grep -Fq 'Label("Share Feedback"'
# Each header URL is distinct, and both use the same existing hover modifier.
logo_source=$(awk '/struct HartBeatLogo: View/{f=1} /struct KnowledgeMultitoolBadge: View/{f=0} f' main.swift)
grep -Fq 'Link(destination: URL(string: "https://hartbeatos.com")!)' <<< "$logo_source"
header_source=$(awk '/private var header: some View/{f=1} /private var automaticVisualToggle: some View/{f=0} f' main.swift)
grep -A2 -F 'HartBeatLogo().frame(width: 220, height: 81)' <<< "$header_source" | grep -Fq '.modifier(InvitationHotSurface())'
title_source=$(awk '/Link\(destination: HarvesterBrand.githubRepository\)/{f=1} /Text\(hartBeatVideoVersion\)/{f=0} f' <<< "$header_source")
grep -Fq 'Text("HartBeat OS\nKnowledge Harvester")' <<< "$title_source"
grep -Fq '.font(.title3.bold())' <<< "$title_source"
grep -Fq '.foregroundStyle(.primary)' <<< "$title_source"
grep -Fq '.multilineTextAlignment(.trailing)' <<< "$title_source"
grep -Fq '.modifier(InvitationHotSurface())' <<< "$title_source"
grep -Fq '.buttonStyle(.plain)' <<< "$title_source"
grep -Fq '.help("Visit the Knowledge Harvester public GitHub repository")' <<< "$title_source"
grep -A1 -F '.accessibilityHint("Opens the public GitHub repository in your browser.")' <<< "$header_source" | grep -Fq 'Text(hartBeatVideoVersion)'
test "$(grep -Fc '.modifier(InvitationHotSurface())' <<< "$header_source")" = 4
echo 'Neutral feedback chooser routes, optional links, independent logo and repository-title hover checks passed.'

# The six native utility buttons and platform menu use the same fill transition.
test "$(grep -Fc '.buttonStyle(UtilityHoverButtonStyle())' main.swift)" = 6
grep -A1 -F 'Button { presentation.panel = .settings } label: { Label("Settings", systemImage: "gearshape") }' main.swift | grep -Fq '.buttonStyle(UtilityHoverButtonStyle())'
grep -A2 -F 'Label(presentation.menuExpanded ? "Close" : "Change",' main.swift | grep -Fq '.buttonStyle(UtilityHoverButtonStyle())'
grep -A2 -F 'Label(presentation.menuExpanded ? "Close" : "Change",' main.swift | grep -Fq '.disabled(appBusy)'
grep -A1 -F 'Button("Instructions") { openInformation(.instructions) }' main.swift | grep -Fq '.buttonStyle(UtilityHoverButtonStyle())'
grep -A1 -F 'Button("About") { openInformation(.about) }' main.swift | grep -Fq '.buttonStyle(UtilityHoverButtonStyle())'
utility_face=$(awk '/private struct UtilityHoverButtonFace/{f=1} /struct FeedbackInvitationButton: View/{f=0} f' InvitationBranding.swift)
grep -Fq 'private var hot: Bool { enabled && hover.active }' <<< "$utility_face"
grep -Fq 'HarvesterBrand.gold.opacity(pressed ? 0.84 : 1)' <<< "$utility_face"
grep -Fq '.foregroundStyle(hot ? Color.black' <<< "$utility_face"
grep -Fq '.background(RoundedRectangle(cornerRadius: 6).fill(fill))' <<< "$utility_face"
grep -Fq '.onHover { inside in hover.active = inside }' <<< "$utility_face"
grep -Fq '.onDisappear { hover.active = false }' <<< "$utility_face"
grep -Fq '.animation(reduceMotion ? nil : .easeInOut(duration: 0.10), value: hot)' <<< "$utility_face"
! grep -Eq '\.overlay|strokeBorder|scaleEffect|offset\(' <<< "$utility_face"
grep -A1 -F 'Button("Choose…") { model.chooseFolder() }' main.swift | grep -Fq '.buttonStyle(UtilityHoverButtonStyle())'
grep -A1 -F 'Button(model.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Paste" : "Clear") { model.pasteOrClearURL() }' main.swift | grep -Fq '.buttonStyle(UtilityHoverButtonStyle())'
download_setup=$(awk '/private var downloadSetup: some View/{f=1} /private var destination: some View/{f=0} f' main.swift)
grep -Fq 'Menu {' <<< "$download_setup"
grep -Fq 'Picker("Direct-download source", selection: $model.platform)' <<< "$download_setup"
grep -Fq 'ForEach(platforms, id: \.self) { item in Text(platformName(item)).tag(item) }' <<< "$download_setup"
grep -Fq '.pickerStyle(.inline)' <<< "$download_setup"
grep -Fq 'UtilityHoverMenuLabel(title: platformName(model.platform))' <<< "$download_setup"
grep -Fq '.menuStyle(.borderlessButton)' <<< "$download_setup"
grep -Fq '.menuIndicator(.hidden)' <<< "$download_setup"
grep -Fq '.frame(width: 146)' <<< "$download_setup"
grep -Fq '.accessibilityValue(platformName(model.platform))' <<< "$download_setup"
grep -Fq '.disabled(appBusy)' <<< "$download_setup"
grep -Fq 'UtilityHoverButtonFace(label: HStack(spacing: 6)' InvitationBranding.swift
echo 'Six utility buttons and platform menu fill transitions, existing selection/actions, disabled state and reduce-motion checks passed.'

# Full-width colored panels and all six actions now share a fill-only hover
# surface. Preserve the original palette, action handlers, and selection.
colored_hover=$(awk '/struct ColoredButtonHoverSurface:|struct ColoredButtonHoverSurface</{f=1} /struct FeedbackInvitationButton: View/{f=0} f' InvitationBranding.swift)
grep -Fq 'private var hot: Bool { enabled && hover.active }' <<< "$colored_hover"
grep -Fq '.onHover { inside in hover.active = inside }' <<< "$colored_hover"
grep -Fq '.onDisappear { hover.active = false }' <<< "$colored_hover"
grep -Fq '.animation(reduceMotion ? nil : .easeInOut(duration: 0.10), value: hot)' <<< "$colored_hover"
! grep -Eq '\.overlay|strokeBorder|scaleEffect|offset\(' <<< "$colored_hover"
panel_style=$(awk '/private struct PanelHeaderStyle: ButtonStyle/{f=1} /private struct PersistentActionButtonStyle: ButtonStyle/{f=0} f' main.swift)
action_style=$(awk '/private struct PersistentActionButtonStyle: ButtonStyle/{f=1} /private struct ReelToReelIcon: Shape/{f=0} f' main.swift)
grep -Fq 'ColoredButtonHoverSurface { hot in' <<< "$panel_style"
grep -Fq '(hot ? 0.36 : 0.21)' <<< "$panel_style"
grep -Fq 'ColoredButtonHoverSurface { hot in' <<< "$action_style"
grep -Fq 'darkInk ? $0 + (1 - $0) * 0.26 : $0 * 0.80' <<< "$action_style"
grep -Fq 'hoverFill = hoverColor ?? Color(red: adjust(red), green: adjust(green), blue: adjust(blue))' <<< "$action_style"
# Only lime and amber override the default hover color.
test "$(grep -Fc 'hoverColor: Color(red:' main.swift)" = 2
grep -Fq '.fill((hot ? hoverFill : fill).opacity(isEnabled ? (configuration.isPressed ? 0.78 : 1.0) : 0.38))' <<< "$action_style"
grep -Fq '.foregroundStyle(isEnabled ? ink : Color.primary.opacity(0.85))' <<< "$action_style"
! grep -Eq '\.overlay|strokeBorder|scaleEffect|offset\(' <<< "$panel_style$action_style"
grep -Fq 'case .download: return .init(red: 0.70, green: 0.90, blue: 0.20, darkInk: true, hoverColor: Color(red: 0.36, green: 0.62, blue: 0.04))' main.swift
grep -Fq 'case .video: return .init(red: 0.86, green: 0.15, blue: 0.20, darkInk: false)' main.swift
grep -Fq 'case .local: return .init(red: 0.00, green: 0.40, blue: 0.84, darkInk: false)' main.swift
grep -Fq 'case .audio: return .init(red: 1.0, green: 0.68, blue: 0.20, darkInk: true, hoverColor: Color(red: 0.88, green: 0.40, blue: 0.04))' main.swift
grep -Fq 'case .screenshot: return .init(red: 1.0, green: 0.40, blue: 0.70, darkInk: true)' main.swift
grep -Fq 'case .localVisual: return .init(red: 0.49, green: 0.22, blue: 0.65, darkInk: false)' main.swift
grep -Fq '.buttonStyle(PanelHeaderStyle(tint: tint))' main.swift
grep -Fq '.buttonStyle(style(activeAction)).disabled(activeDisabled)' main.swift
grep -Fq '.buttonStyle(style(action))' main.swift
grep -Fq 'Button { executeSelected() } label:' main.swift
grep -Fq 'presentation.choose(action)' main.swift
grep -Fq '.accessibilityValue(presentation.selected == action ? "Selected" : "Not selected")' main.swift
echo 'Colored section and action hover states, preserved palette/action routes, and disabled/reduced motion checks passed.'

grep -Fq '.help("The Swiss Army Knife of Knowledge Harvesting")' main.swift
grep -Fq '.frame(width: 560, height:' main.swift
test -s Resources/HartBeatOS-KnowledgeMultitool.png
grep -Fq 'HartBeatOS-KnowledgeMultitool.png" | /usr/bin/shasum -a 256 -c -' build-mac.sh
grep -Fq 'HartBeatOS-KnowledgeMultitool.png" | /usr/bin/shasum -a 256 -c -' install-mac.sh
echo 'Compact interface source checks passed (default Single Mode, full-width headers, section order/colors, startup check, enlarged multitool branding).'
# Recording animation starts only from the native recording-start delegate.
grep -Fq 'item.button?.title = "Starting Capture…"' Capture.swift
grep -Fq 'Task { @MainActor in self.started() }' Capture.swift
sed -n '/private func didStart()/,/private func makeRecordingDot/p' Capture.swift | grep -Fq 'beginRecordingIndicator()'
test "$(grep -c 'beginRecordingIndicator()' Capture.swift)" = 2
grep -Fq 'ProcessInfo.processInfo.systemUptime - started' Capture.swift
grep -Fq 'NSWorkspace.shared.accessibilityDisplayShouldReduceMotion' Capture.swift
grep -Fq 'guard !Task.isCancelled, let self, self.state == .recording' Capture.swift
grep -Fq 'button.title = "Stop Capture · " + sample.elapsed' Capture.swift
grep -Fq 'item?.button?.title = "Saving Capture…"' Capture.swift
grep -Fq 'recordingIndicatorTask?.cancel()' Capture.swift
grep -Fq 'item?.button?.image = nil' Capture.swift
for method in 'func stop()' 'private func streamEnded(' 'private func fail(' 'private func finish('; do
  sed -n "/$method/,/^    }/p" Capture.swift | grep -Fq 'endRecordingIndicator()'
done
grep -Fq '"$ROOT/Tests/RecordingIndicatorPolicyTests.swift"' build-mac.sh
echo 'Screen recording indicator lifecycle wiring checks passed.'

# Model management belongs in Settings, not the daily action list or creator workspace.
if grep -nE 'case .*screenshot, whisper|case \.whisper: model\.|showWhisperManager|openModelManager' CompactActionPolicy.swift main.swift CreatorLibraryView.swift; then
    echo 'Unexpected standalone Whisper action or shortcut.' >&2
    exit 1
fi
grep -A3 -F 'case .settings:' main.swift | grep -Fq 'DownloaderSettingsView(appearance: appearance, model: model, whisperManager: whisperManager,'
grep -Fq 'onOpenWhisper()' main.swift
grep -Fq 'presentation.pendingWhisperWindow = true' main.swift
grep -Fq 'whisperWindow.show(model: model, manager: whisperManager, onClosed:' main.swift
grep -Fq 'owner.panel = .settings' main.swift
grep -Fq '.disabled(whisperWindow.isPresented || presentation.pendingWhisperWindow)' main.swift
grep -Fq 'Button("Refresh") { model.refreshWhisper() }.disabled(whisperManager.running || model.busy)' main.swift
grep -Fq 'showWhisperSettings = true' main.swift
# The main window's content must not expose model readiness or Refresh.
if sed -n '/private var content: some View {/,/^    var body: some View {/p' main.swift | grep -E 'whisperReadiness|refreshWhisper|WhisperModelManagerView'; then
    echo 'Whisper controls remain in main content.' >&2
    exit 1
fi
echo 'Settings-only Whisper placement checks passed.'
# Single and batch entry points use the derived fixed library, never the raw parent.
grep -Fq 'Label("Destination Parent Folder", systemImage: "folder")' main.swift
grep -Fq 'var folder: String { LibraryDestination.library(in: masterFolder).path }' main.swift
grep -Fq 'model.$masterFolder.dropFirst()' main.swift
grep -Fq 'try LibraryDestination.prepare(path: destination)' CreatorLibraryView.swift
grep -Fq 'try LibraryDestination.prepare(path: destination)' VisualKnowledgeView.swift
grep -Fq 'LibraryDestination.nextTranscript(in: outputFolder)' main.swift
if grep -Fq 'NSSavePanel()' main.swift; then
    echo 'Local transcript output must stay in the branded library.' >&2
    exit 1
fi
echo 'Destination Parent Folder wiring checks passed.'
# Still-image output is separate from video and audio recording folders.
grep -Fq 'LibraryDestination.screenShotsFolder(path: destination)' StillCapture.swift
grep -Fq 'static let screenShotsName = "Screen Shots"' LibraryDestination.swift
grep -Fq 'LibraryDestination.screenShotsName' main.swift
if grep -Fq 'ScreenCaptures' main.swift StillCapture.swift; then
    echo 'Old screenshot output name remains in active capture code.' >&2
    exit 1
fi
echo 'Screen Shots destination wiring checks passed.'
# Selecting the action is separate from capturing, and both capture modes save
# before copying. Never copy in the picker, on cancellation or on save failure.
grep -Fq 'case .screenshot: return "Screen Shot"' main.swift
grep -Fq 'case .screenshot: model.captureStillImage()' main.swift
grep -Fq 'case .cancel: return nil' StillCapture.swift
grep -Fq 'ScreenshotOutput.saveOutputs(originalPNG: png, in: folder, stem: stem' StillCapture.swift
grep -Fq 'ScreenshotOutput.copyPNG(imageData, to: .general)' StillCapture.swift
grep -Fq 'saved.copiedToClipboard' main.swift
grep -Fq 'if saved.copyRequested {' main.swift
grep -Fq 'Clipboard unchanged.' main.swift
grep -Fq 'NSButton(checkboxWithTitle: "Automatically copy screen shot to clipboard"' StillCapture.swift
grep -Fq 'copyClipboard.state = ScreenshotOutput.shouldCopyToClipboard() ? .on : .off' StillCapture.swift
grep -Fq 'ScreenshotOutput.rememberCopyToClipboard(copyToClipboardAfterCapture)' StillCapture.swift
grep -Fq 'copyToClipboardAfterCapture: copyToClipboardAfterCapture,' StillCapture.swift
grep -Fq 'copyToClipboardAfterCapture: Bool = false' ScreenshotOutput.swift
grep -Fq 'copiedToClipboard: copyToClipboardAfterCapture && copy(originalPNG)' ScreenshotOutput.swift
echo 'Screen Shot action and opt-in clipboard wiring checks passed.'
# Native screenshot checkbox, preference and successful-result-only Finder wiring.
grep -Fq 'NSButton(checkboxWithTitle: "Open destination folder after capture"' StillCapture.swift
grep -Fq 'openFolder.state = ScreenshotOutput.shouldOpenFolder() ? .on : .off' StillCapture.swift
grep -Fq 'alert.accessoryView = accessory' StillCapture.swift
grep -Fq 'ScreenshotOutput.rememberOpenFolder(openFolderAfterCapture)' StillCapture.swift
grep -Fq 'saved.openDestinationIfRequested(using: { NSWorkspace.shared.open($0) })' main.swift
echo 'Screenshot folder checkbox and Finder wiring checks passed.'
grep -Fq 'NSButton(checkboxWithTitle: "PNG — Original Quality"' StillCapture.swift
grep -Fq 'NSButton(checkboxWithTitle: "JPG — Compressed Image"' StillCapture.swift
grep -Fq 'NSButton(checkboxWithTitle: "Intelligent Background Removal — Transparent PNG"' StillCapture.swift
grep -Fq 'guard !selectedFormats.isEmpty' StillCapture.swift
grep -Fq 'ScreenshotOutput.rememberFormats(selectedFormats)' StillCapture.swift
test "$(grep -c 'SCScreenshotManager.captureImage' StillCapture.swift)" = 1
grep -Fq 'VNGenerateForegroundInstanceMaskRequest()' ScreenshotImageCodec.swift
grep -Fq 'croppedToInstancesExtent: false' ScreenshotImageCodec.swift
grep -Fq 'copy(originalPNG)' ScreenshotOutput.swift
grep -Fq 'NSButton(radioButtonWithTitle: BackgroundRemovalMode.graphics.title' StillCapture.swift
grep -Fq 'NSButton(radioButtonWithTitle: BackgroundRemovalMode.photos.title' StillCapture.swift
grep -Fq 'graphics.isEnabled = sender.state == .on' StillCapture.swift
grep -Fq 'photos.isEnabled = sender.state == .on' StillCapture.swift
grep -Fq 'let backgroundMode = controls.selectedMode' StillCapture.swift
grep -Fq 'alert.beginSheetModal(for: previousWindow)' StillCapture.swift
grep -Fq 'previousWindow.makeKeyAndOrderFront(nil)' StillCapture.swift
test "$(grep -n 'defer {' StillCapture.swift | head -1 | cut -d: -f1)" -lt "$(grep -n 'let alert = NSAlert()' StillCapture.swift | cut -d: -f1)"
if grep -E 'NSPopUpButton|alert.runModal' StillCapture.swift; then
    echo 'Detached modal or popup mode selection remains.' >&2; exit 1
fi
grep -Fq 'if selectedFormats.contains(.transparent) { backgroundMode.remember() }' StillCapture.swift
grep -Fq 'removeBackground(fromPNG: png, mode: backgroundMode)' StillCapture.swift
grep -Fq 'BackgroundMatting.graphics(' ScreenshotImageCodec.swift
grep -Fq 'BackgroundMatting.photos(' ScreenshotImageCodec.swift
grep -Fq 'mode: BackgroundRemovalMode = .graphics' ScreenshotImageCodec.swift
if grep -E '\.automatic|requireGraphicPalette' BackgroundRemoval.swift ScreenshotImageCodec.swift StillCapture.swift; then
    echo 'Automatic mode routing remains.' >&2; exit 1
fi
grep -Fq '"$ROOT/Tests/BackgroundRemovalTests.swift"' build-mac.sh
echo 'Screenshot output-format and local intelligent background-mode wiring checks passed.'
