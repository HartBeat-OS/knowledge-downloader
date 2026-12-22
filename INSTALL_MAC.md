# HartBeat OS Knowledge Downloader — macOS setup and installation

Version-matched setup for v1.8.0 RC17 (build 10817). This candidate is intended for local acceptance testing, not general distribution.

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

## Install the verified test candidate (Richard's existing development checkout)

This is **not** a public installer or an instruction for a new customer to obtain a private development repository. It matches the existing candidate and requires the verified recovered checkout at ~/Developer/HartBeatOS/knowledge-downloader-recovered. Keep the current app and recording data backed up. Quit the current app with Command-Q, extract the ZIP and run:

```bash
cd "$HOME/Downloads/HartBeatOS-KnowledgeDownloader-v1.8.0-RC17" && \
bash prepare-candidate.sh --install-for-test
```

Build-only evaluation: run `bash prepare-candidate.sh` without the installation flag. The script checks the recovered source baseline and overlay hashes, builds into a fresh candidate directory, runs permission-policy, attribution, capture options, action preference and update-policy tests and treats compiler warnings as errors. The install flag stages and verifies the bundle, backs up the previous app, installs it at the canonical Applications path and applies the scoped developer permission-refresh policy if indicated. The script does not install Homebrew packages or publish GitHub changes.

Check the installed application:

```bash
APP="/Applications/HartBeat OS Knowledge Downloader.app"
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist"
/usr/bin/codesign --verify --strict --verbose=2 "$APP"
open "$APP"
```

Expected for this candidate: 1.8.0 (RC17), build 10817. Open About and confirm the displayed candidate. Do not launch a stale build from the Dock; remove the old shortcut and pin the running canonical application. For a subsequent candidate, use its own ZIP name and expected build number.

## macOS recording permissions

Allow only the requested recording mode for the installed application. Under System Settings > Privacy & Security, approve Screen & System Audio Recording for screen/screenshot capture, or System Audio Recording Only if requested for audio. Approve Microphone only when you explicitly enable it for a screen recording. Follow any Quit & Reopen prompt. Exact labels can vary by macOS version.

Ad-hoc signed development builds can change code identity on upgrade. The existing test installer conditionally resets only this application's ScreenCapture grant when its verified ad-hoc code identity changes; the user must approve access again. Never reset all apps' privacy approvals or disable macOS protections. This is a development workaround, not a substitute for stable Developer ID signing and notarization for general distribution. If a permission failure persists, stop, collect the error and troubleshoot the installed version rather than repeatedly toggling approvals.

## Whisper local transcription

Open Whisper Transcription Model Manager. Select an existing compatible .bin model or explicitly download a listed model after reviewing its size and origin. Managed models are stored in ~/.local/share/whisper.cpp/models; managed downloads are checksum-verified. Detected does not mean successfully tested. Test a short sample of speech. Models and whisper-cli are separate from the app; no paid cloud transcription API is required.

## Backups and recovery

The test installer prints BACKUP_PATH, under ~/Developer/HartBeatOS/knowledge-downloader-app-backup.XXXXXX. Preserve that directory and your chosen destination. To roll back, quit the app and use Finder to preserve the new bundle separately before restoring the backed-up application to its original name/path. Never delete recording folders or models during rollback. Verify the restored version and approve recording access if requested.

## Checking for updates

Open About. The app reads its installed version and build from its own bundle and checks the latest stable public GitHub release. If a newer stable version is available, choose Download Latest Version to open the release page in your browser. The app does not download or execute an update automatically. A private repository, missing stable release, offline connection or rate limit is reported as unavailable, not as up to date.

## Public release gate (not yet completed)

Prepare a self-contained release or documented source-build flow that does not rely on Richard's private recovered checkout. Verify exact distribution contents, licenses, signing/notarization, supported OS/architecture, fresh installation and upgrade behavior on a clean Mac. Do not advertise a signed, notarized public installer before it exists.
