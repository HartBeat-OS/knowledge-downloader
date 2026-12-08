# HartBeat OS Video Downloader v1.7.0 — macOS release candidate

**Status:** Local test build. Not publicly released, notarized, or independently verified on macOS.

A free creator-research utility from [HartBeatOS.com](https://hartbeatos.com). Enter a supported HTTPS link and the application identifies YouTube, Instagram or TikTok; it downloads accessible permitted media and produces `video.mp4`, `audio.mp3`, source metadata, and `transcript.md` when source captions or local transcription succeed. The Finder folder opens after processing.

## What's new in v1.7.0

- Uses the founder-provided HartBeat OS logo artwork, automatically selecting a dark/light appearance variant.
- About screen: version, website, copyright, MIT license text, third-party license notice and usage restrictions.
- Installer script compiles `main.swift`, updates the existing local `.app`, installs logo and license resources, then launches it.
- Preserves the v1.6.2 download, audio, caption, transcript, Paste/Clear, and platform detection logic. Media playback and downloading were reported working by the founder on v1.6.2, not retested for v1.7.0.

## Install on Mac mini

See [INSTALL_MAC.md](INSTALL_MAC.md) for dependency commands and model setup.

1. Quit HartBeat OS Video Downloader.
2. Extract the archive into a local folder on your Mac mini.
3. In Terminal, run `bash "/path/to/HartBeat-VideoDownloader-v1.7.0/scripts/build-install-macos.sh"` (replace `/path/to` with the extracted folder's location).
4. Confirm `v1.7.0` in the application, click **About**, and verify light/dark branding. Then test permitted samples on each source platform.

**Do not run the installer directly from an untrusted or modified archive.** This distribution is not signed/notarized. It uses the same existing app path: `~/Applications/HartBeat OS Video Downloader.app`.

### Output

Per video, files can include `video.mp4`, `audio.mp3`, `source-url.txt`, `transcript-status.txt`, `transcript.md`, and retained `captions.srt`. A Markdown transcript is not guaranteed and local transcription can be inaccurate.

## Rights and distribution

**Application source code:** MIT; see [LICENSE](LICENSE). **Brand and logo artwork:** copyright and trademark rights reserved; excluded from the MIT grant, see [BRANDING.md](BRANDING.md). This repository/package would need an explicit file-level branding exception if made public. **Third-party tools/models:** separately licensed, see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Only use the software to obtain material you own or have permission/lawful authority to download. Respect applicable platform terms, copyrights, rate limits, authentication and technical access controls. A publicly viewable post is not inherently licensed for downloading or reuse. Commercial distribution requires further legal review.

## Not in this release

No email capture, Google Drive upload integration, Windows `.exe`, Linux installer, guaranteed platform access, auto-publishing, or Genie/Maestro/Beats integration. The marketing landing page is a separate proposed project.
