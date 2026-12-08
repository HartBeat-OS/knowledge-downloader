# HartBeat OS Video Downloader v1.7.8 — Apple Silicon installation guide
December 8, 2026 | Recovered local build; not a notarized public release.

## 1. Purpose and requirements
Native SwiftUI utility for authorized YouTube, Instagram and TikTok media. The recovered app declares macOS 13.0 minimum; Apple Silicon compatibility must be verified by launch and functional testing. Install Xcode Command Line Tools and Homebrew if absent. Required tools: yt-dlp, ffmpeg/ffprobe, deno. Optional: whisper-cpp and a compatible model. Use media only where downloading and processing are authorized.

## 2. Install the recovered app
Quit the application if running. Back up any existing app before replacing it. Extract the trusted v1.7.8 ZIP into Downloads. Run the following commands on the destination Mac:

```
mkdir -p "$HOME/Applications"
ditto \
  "$HOME/Downloads/HartBeat-VideoDownloader-v1.7.8/HartBeat OS Video Downloader.app" \
  "$HOME/Applications/HartBeat OS Video Downloader.app"
open "$HOME/Applications/HartBeat OS Video Downloader.app"
```

The archive contains main.swift, the app bundle, two logos, Info.plist, MIT license and two older Markdown documents. It does not include the installer script referred to by the historical documentation. Preserve source separately under ~/Library/Application Support/HartBeatOS/VideoDownloader/. Do not bypass macOS security warnings; review signature and origin first.

## 3. Whisper model configuration
The recovered source checks HARTBEAT_WHISPER_MODEL and fixed paths ending in ggml-base.en.bin. The M1 has the multilingual ggml-base.bin, which is not automatically recognized at its current filename. To test with the existing model, quit the app and start its executable directly in Terminal:

```
HARTBEAT_WHISPER_MODEL="$HOME/.local/share/whisper.cpp/models/ggml-base.bin" \
"$HOME/Applications/HartBeat OS Video Downloader.app/Contents/MacOS/HartBeatVideo"
```

Finder launch does not necessarily inherit Terminal environment variables. For normal Finder launch, obtain a compatible English-only ggml-base.en.bin at the documented default path, or later authorize a source change to discover multilingual model files. Do not rename a model misleadingly. Caption-first transcription can work without a local model; local fallback requires a recognized compatible model.

## 4. Acceptance checks
Confirm About and Info.plist show 1.7.8. Test an authorized sample from each supported platform; inspect playable video/audio, source URL, caption provenance and transcript-status.txt. Test a permitted sample without captions to verify local fallback. Record failures and dependency versions. No Mac runtime acceptance, signature/notarization, or reproducible build verification performed during archive recovery.
