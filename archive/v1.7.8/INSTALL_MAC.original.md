# Mac installation and supporting tools

These instructions target the current founder-side Apple Silicon Mac mini. Intel Homebrew is usually at `/usr/local`; Apple Silicon Homebrew is usually at `/opt/homebrew`. The present source has some **Apple Silicon-specific Deno/model paths**; Intel support has not been validated.

## 1. Xcode command-line tools

```bash
xcode-select --install
xcrun swiftc --version
```

## 2. Homebrew

Check for Homebrew using `brew --version`. If missing, use installation instructions at https://brew.sh/ and examine the install command before running it.

## 3. Download and media dependencies

```bash
brew install yt-dlp ffmpeg deno
which yt-dlp ffmpeg ffprobe deno
```

The downloader currently resolves these binaries in `/opt/homebrew/bin` and `/usr/local/bin`. `deno` is required by the current YouTube path at `/opt/homebrew/bin/deno`.

## 4. Optional local speech-to-text fallback

```bash
brew install whisper-cpp
which whisper-cli
```

You must separately obtain a **compatible whisper.cpp ggml model file** from a trusted, appropriately licensed source, then set its full path, for example:

```bash
export HARTBEAT_WHISPER_MODEL="$HOME/models/ggml-base.en.bin"
```

**Important:** Terminal environment variables do not automatically propagate to applications launched from Finder. The program also searches built-in model locations. To persist a model for this app, use a supported default model location, for example `$HOME/.local/share/whisper.cpp/models/ggml-base.en.bin` (create the directory and copy a legitimately obtained compatible model there), or launch the app from an environment that provides the variable. The model is not included in this package.

Without a model, source captions can still produce Markdown; local fallback cannot.

## 5. Compile and install

Quit the running app first. From the extracted package directory:

```bash
bash scripts/build-install-macos.sh
```

The script compiles first and updates `~/Applications/HartBeat OS Video Downloader.app` only if compilation succeeds. It installs the light/dark logo assets and MIT license resource. It does not install Homebrew dependencies or sign/notarize the application. Preserve the existing working app in a backup before testing a release candidate.

## 6. Validation checklist

- UI shows v1.7.0 and the appropriate light/dark logo.
- About opens, HartBeatOS.com link works, MIT license displays.
- Paste/Clear toggles; URL sets platform when downloading.
- Authorized YouTube, Instagram, TikTok downloads produce playable `video.mp4` and `audio.mp3` in QuickTime.
- When captions exist, `transcript.md` identifies caption provenance.
- When captions are absent, transcription works only when the local whisper command and model are configured; otherwise `transcript-status.txt` states why no transcript was made.

## Troubleshooting

If compilation fails, copy the Terminal error output. The installer compiles before overwriting the binary. If captions or audio fail, inspect `transcript-status.txt` and use `ffprobe` to check streams. Some platforms can change their behavior at any time; do not bypass access restrictions.
