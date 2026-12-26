# HartBeat OS Knowledge Harvester — macOS setup and installation

Version-matched setup for v1.8.3 (build 10874), the Apple Silicon macOS stable source edition. No prebuilt Developer ID-signed or notarized application is supplied.

## Planned User Edition — not available in this release

The approved next milestone after RC8 acceptance is a signed/notarized DMG with bundled or explicitly approved in-app installation of audited media-processing engines. Target workflow: download the DMG, drag the app into Applications, open it, review dependency readiness, choose a local Whisper model in Settings, and run Test Your Installation. No user Terminal, Xcode Command Line Tools, Git, Homebrew, or separately installed Python should be required for the future User Edition. The model download and any dependency repair will require consent; the macOS privacy dialogs remain. Source-edition instructions below still apply to this version. [Track the milestone on GitHub](https://github.com/HartBeat-OS/knowledge-harvester/issues/39).

## Requirements

- Apple Silicon Mac (arm64). macOS 15 or later is recommended for all features. Screen recording and screenshots require macOS 15+; system audio capture requires macOS 14.2+. The current app targets macOS 13 for supported non-capture features. Intel and older macOS runtime compatibility have not been established.
- Sufficient writable disk space for recordings, temporary conversion files and optional local speech models.
- For source builds only: Apple Xcode Command Line Tools with a macOS SDK that supports the APIs used here. Install if needed with `xcode-select --install`.
- For media processing: Homebrew-installed tools in /opt/homebrew/bin or /usr/local/bin. The application does not silently install or upgrade these tools.

## First-time dependency setup

Install Homebrew from its official site, https://brew.sh, following its instructions. Then review and run the commands for the features you need:

```bash
brew install yt-dlp ffmpeg deno whisper-cpp
```

FFmpeg provides ffmpeg and ffprobe. yt-dlp is used for supported URL downloads; Deno supports YouTube's JavaScript extraction. whisper-cpp supplies whisper-cli; a compatible model is also needed for local speech transcription. A screenshot alone does not need any of these command-line tools. To update tools that you already installed, review:

```bash
brew update
brew upgrade yt-dlp ffmpeg deno whisper-cpp
```

Omit packages that you have not installed or do not use. Platform changes can break URL downloading even with updated tools. YouTube extraction may retrieve JavaScript components from npm through yt-dlp. Homebrew and other upstream services have their own terms and licenses.

## Build and install from the source release

1. Install the prerequisites above if needed. Quit any previous version of the app with Command-Q.
2. Open Terminal and create a fresh checkout from the public stable tag v1.8.3:

```bash
mkdir -p "$HOME/Developer/HartBeatOS" && \
RELEASE_DIR=$(mktemp -d "$HOME/Developer/HartBeatOS/HartBeatOS-KnowledgeHarvester-v1.8.3.XXXXXX") && \
git clone --branch v1.8.3 --single-branch \
  https://github.com/HartBeat-OS/knowledge-harvester.git "$RELEASE_DIR" && \
cd "$RELEASE_DIR" && git rev-parse HEAD
```

3. Verify the displayed commit against the [public stable release](https://github.com/HartBeat-OS/knowledge-harvester/releases/tag/v1.8.3). Review the scripts, then run:

```bash
bash build-mac.sh && bash install-mac.sh --install
```

Alternatively run `bash install.command` from the verified checkout. No private checkout, developer account, or separate overlay is required. Do not use sudo. The installer requires write permission to /Applications. The direct Git checkout is recommended for this release because a browser-extracted RC8 source tree failed to execute a freshly compiled test on one Mac; the exact cause of that earlier denial was not established.

The build runs automated Swift tests, permission policy checks and interface source checks and treats compiler warnings as errors; it creates a locally ad-hoc-signed app. The installer verifies the exact bundle version, signature and icon before replacing supported previous copies, backs those copies up, and opens the canonical installed application. The installer never silently installs third-party software. For build-only evaluation run `bash build-mac.sh`. Rebuild from a fresh checkout if a build already exists.

Verify the version and signature:

```bash
APP="/Applications/HartBeat OS Knowledge Harvester.app"
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist"
/usr/bin/codesign --verify --strict --verbose=2 "$APP"
open "$APP"
```

Expected: version 1.8.3, build 10874, with no release-candidate marker, under the Knowledge Harvester name. The installer backs up supported previous app copies instead of leaving competing Dock entries. The same bundle identifier and settings keys are retained; recording access may require renewed consent because the locally signed binary changed. If the Dock opens an older copy, remove that shortcut and pin the currently running canonical app. Locally built applications are not notarized; do not bypass Gatekeeper or disable platform security.

## macOS recording permissions

Allow only the requested recording mode for the installed application. Under System Settings > Privacy & Security, approve Screen & System Audio Recording for screen/screenshot capture, or System Audio Recording Only if requested for audio. Approve Microphone only when you explicitly enable it for a screen recording. Follow any Quit & Reopen prompt. Exact labels can vary by macOS version.

Ad-hoc signed local builds can change code identity on upgrade. The local source installer conditionally resets only this application's ScreenCapture grant when its verified ad-hoc code identity changes; the user must approve access again. Never reset all apps' privacy approvals or disable macOS protections. This is a local-source installation workaround, not a substitute for stable Developer ID signing and notarization for general distribution. If a permission failure persists, stop, collect the error and troubleshoot the installed version rather than repeatedly toggling approvals.

## Whisper local transcription

Open Settings, check Local Whisper status (Refresh rechecks readiness), then open Whisper Transcription Model Manager. Select an existing compatible .bin model or explicitly download a listed model after reviewing its size and origin. Managed models are stored in ~/.local/share/whisper.cpp/models; managed downloads are checksum-verified. Detected does not mean successfully tested. Test a short sample of speech. Models and whisper-cli are separate from the app; no paid cloud transcription API is required.

## Backups and recovery

The local source installer prints BACKUP_PATH, under ~/Library/Application Support/HartBeatOS/Knowledge Harvester/Backups/install.XXXXXX. New app backups use the Harvester directory; previous backups are not modified. Preserve that directory and your chosen destination. To roll back, quit the app and use Finder to preserve the new bundle separately before restoring the appropriate backed-up application to its original name/path (system-harvester = /Applications/HartBeat OS Knowledge Harvester.app; system-knowledge = /Applications/HartBeat OS Knowledge Downloader.app; system-video = /Applications/HartBeat OS Video Downloader.app; user-harvester, user-knowledge and user-video = the corresponding paths under ~/Applications). Never delete recording folders or models during rollback. Verify the restored version and approve recording access if requested.

## Checking for updates

Open About. The app reads its installed version and build from its own bundle and checks the latest stable public GitHub release. If a newer stable version is available, choose Download Latest Version to open the release page in your browser. The app does not download or execute an update automatically. A private repository, missing stable release, offline connection or rate limit is reported as unavailable, not as up to date.

## Distribution limitations

This stable release provides source, not a signed/notarized installer. The macOS build and all local model/tool installations are performed on the user's machine. Dependency versions, platform accessibility and codec obligations can vary. See Credits & Licenses and the release notes. Do not interpret an available URL, a media file, or machine-generated transcript as an authorization to redistribute that material.

The default master is `~/Downloads`; new output goes in its fixed child `HartBeat_OS_Knowledge_Harvester_Library`. Upgrades preserve the master location (former default library names use their parent). No existing files or folders are moved, renamed or deleted. The chosen master must exist; reconnect external volumes before processing.
