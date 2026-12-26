#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$PWD"
APP="$ROOT/build/HartBeat OS Knowledge Harvester.app"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
  echo 'Requires an Apple Silicon Mac.' >&2; exit 1
fi
[[ ! -e "$APP" ]] || { echo "Build already exists: $APP. Use a fresh source directory." >&2; exit 1; }
mkdir -p "$ROOT/build"
STAGE=$(mktemp -d "$ROOT/build/.candidate.XXXXXX")
BUNDLE="$STAGE/HartBeat OS Knowledge Harvester.app"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"
/usr/bin/ditto "$ROOT/Resources" "$BUNDLE/Contents/Resources"
cp "$ROOT/Info.plist" "$BUNDLE/Contents/Info.plist"
# Explicitly bundle the verified original code license and version-matched offline help.
cp "$ROOT/LICENSE" "$BUNDLE/Contents/Resources/LICENSE.txt"
cp "$ROOT/USER_GUIDE.md" "$ROOT/INSTALL_MAC.md" "$BUNDLE/Contents/Resources/"
for document in LICENSE.txt USER_GUIDE.md INSTALL_MAC.md ThirdPartyNotices.txt HartBeatOS-Header.png HartBeatOS-KnowledgeMultitool.png HartBeatOS-CrowdBuild-Invitation.jpg HartBeatOS-Genie.webp HartBeatOS-Maestro.webp HartBeatOS-Beats-Army.webp HartBeatOS-In-Action.webp; do
  [[ -s "$BUNDLE/Contents/Resources/$document" ]] || { echo "Missing bundled resource: $document"; exit 1; }
done
for sample in "Test.mp3" "Test.aiff" "Expected Transcript.txt" "README.md"; do
  cmp "$ROOT/Resources/Test Media/$sample" "$BUNDLE/Contents/Resources/Test Media/$sample"
done
printf '%s  %s\n' 'b0bb564df41eaf60c50d987823653d4e621613264aac249fc2369cd964afd998' "$BUNDLE/Contents/Resources/Test Media/Test.mp3" | /usr/bin/shasum -a 256 -c -
printf '%s  %s\n' '9665a9e546022641cb6518179d5aa8662e8bd8e1239ddd1454ad0346486a2c80' "$BUNDLE/Contents/Resources/Test Media/Test.aiff" | /usr/bin/shasum -a 256 -c -
cmp "$ROOT/LICENSE" "$BUNDLE/Contents/Resources/LICENSE.txt"
cmp "$ROOT/USER_GUIDE.md" "$BUNDLE/Contents/Resources/USER_GUIDE.md"
cmp "$ROOT/INSTALL_MAC.md" "$BUNDLE/Contents/Resources/INSTALL_MAC.md"
cmp "$ROOT/Resources/ThirdPartyNotices.txt" "$BUNDLE/Contents/Resources/ThirdPartyNotices.txt"
cmp "$ROOT/Resources/HartBeatOS-Header.png" "$BUNDLE/Contents/Resources/HartBeatOS-Header.png"
cmp "$ROOT/Resources/HartBeatOS-KnowledgeMultitool.png" "$BUNDLE/Contents/Resources/HartBeatOS-KnowledgeMultitool.png"
printf '%s  %s\n' 'a14e3ac1ce8275f1c2cc70ba6de7cf81cb05dcdfdc7faad94d65ad513cb02e1b' "$BUNDLE/Contents/Resources/HartBeatOS-KnowledgeMultitool.png" | /usr/bin/shasum -a 256 -c -
cmp "$ROOT/Resources/HartBeatOS-CrowdBuild-Invitation.jpg" "$BUNDLE/Contents/Resources/HartBeatOS-CrowdBuild-Invitation.jpg"
printf '%s  %s\n' '660cbcd9e0056ce95aef3a34dfc2078906afd08fe6f9863e8b8a4d5930aeee7a' "$BUNDLE/Contents/Resources/HartBeatOS-CrowdBuild-Invitation.jpg" | /usr/bin/shasum -a 256 -c -
cmp "$ROOT/Resources/HartBeatOS-Genie.webp" "$BUNDLE/Contents/Resources/HartBeatOS-Genie.webp"
printf '%s  %s\n' '195f725eb5b41d1961c353739a26149b20fae030e43579e23affa1fac78234f1' "$BUNDLE/Contents/Resources/HartBeatOS-Genie.webp" | /usr/bin/shasum -a 256 -c -
cmp "$ROOT/Resources/HartBeatOS-Maestro.webp" "$BUNDLE/Contents/Resources/HartBeatOS-Maestro.webp"
printf '%s  %s\n' '6d221bdbfca03a20c5a06a18b68c35b84dc1f59865ae3fd167f14c98f7993a16' "$BUNDLE/Contents/Resources/HartBeatOS-Maestro.webp" | /usr/bin/shasum -a 256 -c -
cmp "$ROOT/Resources/HartBeatOS-Beats-Army.webp" "$BUNDLE/Contents/Resources/HartBeatOS-Beats-Army.webp"
printf '%s  %s\n' 'c7f266a97738fa1ab14956d78f5e941baae4e8a8c52b9272d84776ba9848d42d' "$BUNDLE/Contents/Resources/HartBeatOS-Beats-Army.webp" | /usr/bin/shasum -a 256 -c -
cmp "$ROOT/Resources/HartBeatOS-In-Action.webp" "$BUNDLE/Contents/Resources/HartBeatOS-In-Action.webp"
printf '%s  %s\n' 'd485ffed9252c8d89dffb44eff61094d9c7547a0b4148c9c39a85e76b20bd990' "$BUNDLE/Contents/Resources/HartBeatOS-In-Action.webp" | /usr/bin/shasum -a 256 -c -
/usr/bin/plutil -lint "$BUNDLE/Contents/Info.plist"
ICON="$BUNDLE/Contents/Resources/HartBeatOS-KnowledgeHarvester.icns"
printf '%s  %s\n' '7efe65198aa9ec3cf6b90472660fadec08794f791194194963a0227e61efdc81' "$ICON" | /usr/bin/shasum -a 256 -c -
echo "=== Test screen permission decision policy ==="
/bin/bash "$ROOT/Tests/ScreenPermissionPolicyTests.sh"
echo "=== Test capture source attribution ==="
/usr/bin/xcrun swiftc -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/CaptureSource.swift" "$ROOT/Tests/CaptureSourceTests.swift" \
  -o "$STAGE/capture-source-tests"
"$STAGE/capture-source-tests"
mv "$STAGE/capture-source-tests" "$ROOT/build/capture-source-tests"
echo "=== Test capture options ==="
/usr/bin/xcrun swiftc -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/CaptureOptions.swift" "$ROOT/Tests/CaptureOptionsTests.swift" \
  -o "$STAGE/capture-options-tests"
"$STAGE/capture-options-tests"
mv "$STAGE/capture-options-tests" "$ROOT/build/capture-options-tests"
echo "=== Test branded library destination ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/LibraryDestination.swift" "$ROOT/Tests/LibraryDestinationTests.swift" \
  -o "$STAGE/library-destination-tests"
"$STAGE/library-destination-tests"
mv "$STAGE/library-destination-tests" "$ROOT/build/library-destination-tests"
echo "=== Test Whisper Model Manager frame layout ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/WhisperWindowLayout.swift" "$ROOT/Tests/WhisperWindowLayoutTests.swift" \
  -o "$STAGE/whisper-window-layout-tests"
"$STAGE/whisper-window-layout-tests"
mv "$STAGE/whisper-window-layout-tests" "$ROOT/build/whisper-window-layout-tests"
echo "=== Test screenshot save and clipboard ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/LibraryDestination.swift" "$ROOT/ScreenshotOutput.swift" "$ROOT/ScreenshotImageCodec.swift" "$ROOT/BackgroundRemoval.swift" "$ROOT/Tests/ScreenshotOutputTests.swift" \
  -o "$STAGE/screenshot-output-tests"
"$STAGE/screenshot-output-tests"
mv "$STAGE/screenshot-output-tests" "$ROOT/build/screenshot-output-tests"
echo "=== Test Intelligent Background Removal ==="
/usr/bin/xcrun swiftc -warnings-as-errors -O -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/BackgroundRemoval.swift" "$ROOT/ScreenshotImageCodec.swift" "$ROOT/Tests/BackgroundRemovalTests.swift" \
  -o "$STAGE/background-removal-tests"
"$STAGE/background-removal-tests"
mv "$STAGE/background-removal-tests" "$ROOT/build/background-removal-tests"
echo "=== Test recording indicator policy ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/RecordingIndicatorPolicy.swift" "$ROOT/Tests/RecordingIndicatorPolicyTests.swift" \
  -o "$STAGE/recording-indicator-tests"
"$STAGE/recording-indicator-tests"
mv "$STAGE/recording-indicator-tests" "$ROOT/build/recording-indicator-tests"
echo "=== Test compact action preferences ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/CompactActionPolicy.swift" "$ROOT/Tests/CompactActionPolicyTests.swift" \
  -o "$STAGE/compact-action-tests"
"$STAGE/compact-action-tests"
mv "$STAGE/compact-action-tests" "$ROOT/build/compact-action-tests"
echo "=== Test release update policy ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/ReleaseUpdatePolicy.swift" "$ROOT/Tests/ReleaseUpdatePolicyTests.swift" \
  -o "$STAGE/release-update-tests"
"$STAGE/release-update-tests"
mv "$STAGE/release-update-tests" "$ROOT/build/release-update-tests"
echo "=== Test Creator Library policy ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/CreatorLibraryPolicy.swift" "$ROOT/Tests/CreatorLibraryPolicyTests.swift" \
  -o "$STAGE/creator-library-tests"
"$STAGE/creator-library-tests"
mv "$STAGE/creator-library-tests" "$ROOT/build/creator-library-tests"
echo "=== Test Creator Library storage ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/CreatorLibraryPolicy.swift" "$ROOT/CreatorLibraryStorage.swift" "$ROOT/Tests/CreatorLibraryStorageTests.swift" \
  -o "$STAGE/creator-storage-tests"
"$STAGE/creator-storage-tests"
mv "$STAGE/creator-storage-tests" "$ROOT/build/creator-storage-tests"
echo "=== Test source description and hashtags ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/SourceMetadata.swift" "$ROOT/Tests/SourceMetadataTests.swift" \
  -o "$STAGE/source-metadata-tests"
"$STAGE/source-metadata-tests"
mv "$STAGE/source-metadata-tests" "$ROOT/build/source-metadata-tests"
echo "=== Test Intelligent Video Frame Harvester ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/ProcessingProgress.swift" "$ROOT/VisualKnowledgePolicy.swift" "$ROOT/VisualKnowledgeEngine.swift" "$ROOT/CreatorLibraryPolicy.swift" "$ROOT/CreatorLibraryStorage.swift" "$ROOT/Tests/VisualKnowledgeTests.swift" \
  -o "$STAGE/visual-knowledge-tests"
"$STAGE/visual-knowledge-tests"
mv "$STAGE/visual-knowledge-tests" "$ROOT/build/visual-knowledge-tests"
echo "=== Check SwiftUI source compatibility ==="
/bin/bash "$ROOT/Tests/SwiftUICompatibilityTests.sh"
/bin/bash "$ROOT/Tests/ProcessingProgressTests.sh"
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/ProcessingProgress.swift" "$ROOT/Tests/ProcessingProgressTests.swift" -o "$STAGE/processing-progress-tests"
"$STAGE/processing-progress-tests"
mv "$STAGE/processing-progress-tests" "$ROOT/build/processing-progress-tests"
echo "=== Check compact interface source policy ==="
/bin/bash "$ROOT/Tests/CompactInterfaceTests.sh"
/bin/bash "$ROOT/Tests/WhisperModelManagerTests.sh"
echo "=== Check illustrated Instructions ==="
/bin/bash "$ROOT/Tests/IllustratedInstructionsTests.sh"
/bin/bash "$ROOT/Tests/ReadableNamingTests.sh"
echo "=== Check invitation branding ==="
/bin/bash "$ROOT/Tests/InvitationBrandingTests.sh"
echo "=== Check independent information windows ==="
/bin/bash "$ROOT/Tests/InformationWindowTests.sh"
echo "=== Decode bundled mission illustrations at original resolutions ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/Tests/InvitationArtworkTests.swift" -o "$STAGE/invitation-artwork-tests"
"$STAGE/invitation-artwork-tests" "$BUNDLE/Contents/Resources"
mv "$STAGE/invitation-artwork-tests" "$ROOT/build/invitation-artwork-tests"
echo "=== Check sharing invitation source policy ==="
/bin/bash "$ROOT/Tests/ShareInvitationTests.sh"
echo "=== Test sharing invitation text ==="
/usr/bin/xcrun swiftc -warnings-as-errors -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/ShareInvitationPolicy.swift" "$ROOT/Tests/ShareInvitationPolicyTests.swift" -o "$STAGE/share-invitation-tests"
"$STAGE/share-invitation-tests"
mv "$STAGE/share-invitation-tests" "$ROOT/build/share-invitation-tests"
echo "=== Compile application (warnings are errors) ==="
/usr/bin/xcrun swiftc -warnings-as-errors -O -parse-as-library -target arm64-apple-macos13.0 \
  "$ROOT/main.swift" "$ROOT/ProcessingProgress.swift" "$ROOT/ProcessingProgressView.swift" "$ROOT/ShareInvitationPolicy.swift" "$ROOT/ShareInvitationView.swift" "$ROOT/InvitationBranding.swift" "$ROOT/IllustratedInstructions.swift" "$ROOT/LibraryDestination.swift" "$ROOT/VisualKnowledgePolicy.swift" "$ROOT/VisualKnowledgeEngine.swift" "$ROOT/VisualKnowledgeView.swift" "$ROOT/SourceMetadata.swift" "$ROOT/CreatorLibraryPolicy.swift" "$ROOT/CreatorLibraryStorage.swift" "$ROOT/CreatorLibraryEngine.swift" "$ROOT/CreatorLibraryView.swift" "$ROOT/CompactActionPolicy.swift" "$ROOT/ReleaseUpdatePolicy.swift" "$ROOT/ReleaseUpdateView.swift" "$ROOT/SystemAudioCapture.swift" "$ROOT/RecordingIndicatorPolicy.swift" "$ROOT/Capture.swift" "$ROOT/StillCapture.swift" "$ROOT/ScreenshotOutput.swift" "$ROOT/ScreenshotImageCodec.swift" "$ROOT/BackgroundRemoval.swift" "$ROOT/CaptureOptions.swift" "$ROOT/CaptureSource.swift" "$ROOT/RegionEditor.swift" "$ROOT/WhisperModelManager.swift" "$ROOT/WhisperWindowLayout.swift" \
  -o "$BUNDLE/Contents/MacOS/HartBeatVideo"
/usr/bin/plutil -lint "$ROOT/CaptureEntitlements.plist"
/usr/bin/codesign --force --sign - --entitlements "$ROOT/CaptureEntitlements.plist" "$BUNDLE"
/usr/bin/codesign --verify --strict --verbose=2 "$BUNDLE"
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$BUNDLE/Contents/Info.plist")
[[ "$VERSION" == 1.8.4 ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$BUNDLE/Contents/Info.plist")" == com.hartbeatos.videodownloader ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleDisplayName' "$BUNDLE/Contents/Info.plist")" == "HartBeat OS Knowledge Harvester" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleName' "$BUNDLE/Contents/Info.plist")" == "HartBeat OS Knowledge Harvester" ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print HartBeatReleaseCandidate' "$BUNDLE/Contents/Info.plist")" == RC8 ]]
[[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$BUNDLE/Contents/Info.plist")" == 10882 ]]
[[ ! -e "$APP" ]]
mv "$BUNDLE" "$APP"
rmdir "$STAGE"
echo "Built v$VERSION at $APP. Existing installed apps and GitHub were not modified."
/usr/bin/file "$APP/Contents/MacOS/HartBeatVideo"
