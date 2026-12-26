# HartBeat OS Knowledge Harvester — macOS setup and installation

Version-matched setup for v1.8.4 RC8 (build 10882), the Apple Silicon macOS development candidate. Public stable release remains v1.8.3 (build 10874). No prebuilt Developer ID-signed or notarized application is supplied.

## Requirements

- Apple Silicon Mac (arm64). macOS 15 or later is recommended for all features. Screen recording and screenshots require macOS 15+; system audio capture requires macOS 14.2+. The current app targets macOS 13 for supported non-capture features. Intel and older macOS runtime compatibility have not been established.
- Sufficient writable disk space for recordings, temporary conversion files and optional local speech models.
- For source builds only: Apple Xcode Command Line Tools with a macOS SDK that supports the APIs used here. Install if needed with `xcode-select --install`.
- For media processing: Homebrew-installed tools in /opt/homebrew/bin or /usr/local/bin. The application does not silently install or upgrade these tools.

## First-time dependency setup

Run `xcode-select --install` if the Command Line Tools are missing. Move or minimize Terminal if the installation dialog is hidden behind it. Click Install, complete the prompts, and wait for the success message. Verify with `xcode-select -p`, `git --version`, and `xcrun swiftc --version`.

Install Homebrew from its official site, https://brew.sh, following its instructions. If its installer download returns HTTP 503, wait briefly and retry via the official URL; do not substitute an unofficial mirror. On Apple Silicon, follow the installer’s printed shell environment instructions (typically `eval "$(/opt/homebrew/bin/brew shellenv zsh)"` and adding that line once to ~/.zprofile). Verify `brew --version`. Then review and run the commands for the features you need:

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
2. Open Terminal and create a fresh checkout from the development branch 1.8.4-RC8:

```bash
BASE="$HOME/Developer/HartBeatOS/HartBeatOS-KnowledgeHarvester-v1.8.4-RC8"
RELEASE_DIR="$BASE"
n=2
while [ -e "$RELEASE_DIR" ] || [ -L "$RELEASE_DIR" ]; do
    RELEASE_DIR="$BASE ($n)"
    n=$((n+1))
done
mkdir -p "$HOME/Developer/HartBeatOS" && mkdir "$RELEASE_DIR" && \
git clone --branch 1.8.4-RC8 --single-branch \
  https://github.com/HartBeat-OS/knowledge-harvester.git "$RELEASE_DIR" && \
cd "$RELEASE_DIR" && git rev-parse HEAD
```

3. Stay in the newly cloned folder (if you open a new Terminal, return to that folder with cd). A “not a git repository” error means you are in the wrong directory. Verify the displayed commit against the [RC8 candidate branch](https://github.com/HartBeat-OS/knowledge-harvester/tree/1.8.4-RC8) and your supplied test-build commit. Review the scripts, then run:

```bash
bash build-mac.sh && bash install-mac.sh --install
```

Alternatively run `bash install.command` from the verified checkout. No private checkout, developer account, or separate overlay is required. Do not use sudo. The installer requires write permission to /Applications. The direct Git checkout is recommended for this release because a browser-extracted v1.8.3 RC8 source tree failed to execute a freshly compiled test on one Mac; the exact cause of that earlier denial was not established.

The build runs automated Swift tests, permission policy checks and interface source checks and treats compiler warnings as errors; it creates a locally ad-hoc-signed app. The installer verifies the exact bundle version, signature and icon before replacing supported previous copies, backs those copies up, and opens the canonical installed application. The installer never silently installs third-party software. For build-only evaluation run `bash build-mac.sh`. Rebuild from a fresh checkout if a build already exists.

Verify the version and signature:

```bash
APP="/Applications/HartBeat OS Knowledge Harvester.app"
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist"
/usr/bin/codesign --verify --strict --verbose=2 "$APP"
open "$APP"
```

Expected: version 1.8.4, build 10882, with release-candidate marker RC8, under the Knowledge Harvester name. The installer backs up supported previous app copies instead of leaving competing Dock entries. The same bundle identifier and settings keys are retained; recording access may require renewed consent because the locally signed binary changed. If the Dock opens an older copy, remove that shortcut and pin the currently running canonical app. Locally built applications are not notarized; do not bypass Gatekeeper or disable platform security.

## macOS recording permissions

Allow only the requested recording mode for the installed application. Under System Settings > Privacy & Security, approve Screen & System Audio Recording for screen/screenshot capture, or System Audio Recording Only if requested for audio. Approve Microphone only when you explicitly enable it for a screen recording. Follow any Quit & Reopen prompt. Exact labels can vary by macOS version.

Ad-hoc signed local builds can change code identity on upgrade. The local source installer conditionally resets only this application's ScreenCapture grant when its verified ad-hoc code identity changes; the user must approve access again. Never reset all apps' privacy approvals or disable macOS protections. This is a local-source installation workaround, not a substitute for stable Developer ID signing and notarization for general distribution. If a permission failure persists, stop, collect the error and troubleshoot the installed version rather than repeatedly toggling approvals.

## Whisper local transcription

1. Open **Settings → Whisper Transcription Model Manager**. The independent window can be moved by its title bar and resized by its edges. Scroll the content, including expanded Advanced Options, vertically; the main action and Close stay visible at the bottom. Closing or successfully verifying an existing model returns to Settings. During verification/download, Close is unavailable; a running download can be cancelled. Choose the recommended listed model (or intentionally choose another supported size). Most users need only one model.
2. If it is not installed, select **Download & Install Selected Model**, review the size and source, and explicitly confirm. The app verifies the managed download and selects it; the manager stays open for optional additional model installations.
3. To activate an already installed listed model, select it and click **Verify & Use Model**. After successful SHA-256 verification and activation, the manager closes automatically. If verification fails, it remains open with the error. Use **Close** to dismiss without applying an unconfirmed selection.
4. Optional: expand **Advanced Options** only if needed. **Automatically Select Installed Model** clears a manual choice and restores local discovery (honoring a valid configured HARTBEAT_WHISPER_MODEL override, otherwise preferring an installed model within the RAM recommendation). It never downloads a model. **Use an Existing Model File…** selects a readable compatible .bin file you already have, including outside the usual model folders. A detected or manually selected file is not necessarily checksum-verified.
5. In Settings, check Local Whisper status. Refresh rechecks detection, not transcription. Test a short authorized speech sample.

Managed models are stored in ~/.local/share/whisper.cpp/models; managed downloads are checksum-verified. Models and whisper-cli are separate from the app; no paid cloud transcription API is required.

## Test Your Installation

<!-- test-media -->

1. In Settings → Software & Dependencies, check that FFmpeg, FFprobe and whisper-cli are detected; use Refresh if needed. Detection is not a functional test.
2. In Settings → Whisper Transcription Model Manager, download and select the recommended model (or verify and use an existing model). Close Settings.
3. Use the **Show Test Media in Finder** button in this in-app guide, or locate the original speech files in the repository's [Resources/Test Media folder](Resources/Test%20Media). The installed application also contains both samples, so an internet connection is not needed to obtain them after installation.
4. On the main screen, click **Change**, select **Local Media — Generate Transcript Only**, then click the blue action button. In the file picker press Command-Shift-G and enter /Applications/HartBeat OS Knowledge Harvester.app/Contents/Resources/Test Media. Select Test.mp3 (or Test.aiff) and confirm.
5. If macOS asks for permission to access Downloads, choose **Allow** if that is your intended destination. You can manage the permission under System Settings → Privacy & Security → Files and Folders.
6. Wait for transcription. Finder reveals the resulting Markdown transcript. With the default destination the first external sample goes to ~/Downloads/HartBeat_OS_Knowledge_Harvester_Library/Local Media/Test/transcript.md. A repeated test creates Test (2), Test (3), and so on rather than replacing the earlier output.
7. Open transcript.md and compare the spoken content with Expected Transcript.txt. The sample says “This is a test of the Hart Beat O S Knowledge Harvester. We are testing local speech transcription. Envisioned by one, built by many.” Minor spelling or punctuation differences are normal. If the transcript is missing or materially incorrect, confirm the selected model, dependencies and error/status messages; try the recommended smaller model if necessary.

The MP3 and AIFF contain the same original synthetic speech. Only one is required; testing both verifies two different input formats. The sample does not test URL downloading or screen capture. Installation observations and screenshots are dated December 25, 2026; dependency versions and macOS dialogs may change.

## Backups and recovery

The local source installer prints BACKUP_PATH, under ~/Library/Application Support/HartBeatOS/Knowledge Harvester/Backups/install.XXXXXX. These internal backup and staging names deliberately use unique suffixes to protect recovery data. They are not normal user library filenames. New app backups use the Harvester directory; previous backups are not modified. Preserve that directory and your chosen destination. To roll back, quit the app and use Finder to preserve the new bundle separately before restoring the appropriate backed-up application to its original name/path (system-harvester = /Applications/HartBeat OS Knowledge Harvester.app; system-knowledge = /Applications/HartBeat OS Knowledge Downloader.app; system-video = /Applications/HartBeat OS Video Downloader.app; user-harvester, user-knowledge and user-video = the corresponding paths under ~/Applications). Never delete recording folders or models during rollback. Verify the restored version and approve recording access if requested.

## Checking for updates

Open About. The app reads its installed version and build from its own bundle and checks the latest stable public GitHub release. If a newer stable version is available, choose Download Latest Version to open the release page in your browser. The app does not download or execute an update automatically. A private repository, missing stable release, offline connection or rate limit is reported as unavailable, not as up to date.

## Distribution limitations

This stable release provides source, not a signed/notarized installer. The macOS build and all local model/tool installations are performed on the user's machine. Dependency versions, platform accessibility and codec obligations can vary. See Credits & Licenses and the release notes. Do not interpret an available URL, a media file, or machine-generated transcript as an authorization to redistribute that material.

The default master is `~/Downloads`; new output goes in its fixed child `HartBeat_OS_Knowledge_Harvester_Library`. Upgrades preserve the master location (former default library names use their parent). No existing files or folders are moved, renamed or deleted. The chosen master must exist; reconnect external volumes before processing.
