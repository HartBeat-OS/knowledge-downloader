# Install HartBeat OS Video Downloader (macOS)

## Step 1 — Install dependencies

This application requires Apple's Command Line Tools, Homebrew, yt-dlp, FFmpeg (including ffprobe), and Deno for its current YouTube support.

1. Open Terminal and install Apple's command-line tools (skip if already installed):

   ```bash
   xcode-select --install
   xcrun swiftc --version
   ```

2. If Homebrew is not installed, follow its official installation instructions at <https://brew.sh/>. Review the command there before running it. On Apple Silicon, Homebrew normally installs under `/opt/homebrew`; Intel builds have not been validated.

3. Install downloader dependencies:

   ```bash
   brew install yt-dlp ffmpeg deno
   which yt-dlp ffmpeg ffprobe deno
   ```

4. Optional: local speech-to-text when no captions are available:

   ```bash
   brew install whisper-cpp
   ```

   Obtain a compatible, appropriately licensed `ggml-base.en.bin` speech model separately and place it in `~/.local/share/whisper.cpp/models/`. The program does not bundle or download a model. Without it, the program can still create transcripts from available source captions.

## Step 2 — Install HartBeat OS Video Downloader

1. Download a release ZIP from the GitHub repository after its owner publishes it.
2. Extract the ZIP in Finder.
3. Quit the running HartBeat OS Video Downloader.
4. In Terminal type `bash ` (including a space), drag the extracted `install.command` into Terminal, and press Return. Alternatively, if you extracted into the default Downloads path, run:

   ```bash
   bash "$HOME/Downloads/HartBeat-VideoDownloader-v1.7.4/install.command"
   ```

5. Open `~/Applications/HartBeat OS Video Downloader.app` and confirm version 1.7.4. The installer updates the *existing* app in this folder; it does not create version-numbered app copies. If you keep the app elsewhere, move your one canonical app into `~/Applications` before updating, or adjust the installer deliberately.
6. Open **About → View MIT License** and verify the full license is displayed.
7. Test **System / Light / Dark** and a permitted video URL; review `transcript-status.txt` if a transcript was not created.

### GitHub repository setup (maintainer)

Before publishing, replace the placeholder URL in `repository-url.txt` with the real repository address (`https://github.com/owner/repo`). Publish `INSTALL_MAC.md` at the repository root and create a tagged GitHub Release so **Check for Updates** has a `releases/latest` destination. Until configured, the app displays an explanatory note rather than an inaccurate link. The app **does not auto-download or execute updates**.

### Limitations

This is a local test build, not a signed or notarized public release. Only download content you own or are authorized to download, and follow applicable platform terms and access restrictions. The MIT license applies to application code, not HartBeat OS branding or third-party tools. Publishing an open-source repository requires a separate branding notice and third-party license review.
