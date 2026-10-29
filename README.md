# HartBeat OS Video Downloader

**A free, open-source macOS utility for video research, audio extraction, and transcription.**

Built by [HartBeat OS](https://hartbeatos.com) — *Your Business AI Operating System.*

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/Platform-macOS-lightgrey)
![Language](https://img.shields.io/badge/Language-Swift-orange)

## Welcome

HartBeat OS Video Downloader helps content creators, researchers, educators, and developers organize video research into a local knowledge library.

Our mission is simple: **Make useful technology accessible to everyone.**

This utility is our contribution to the open-source community. It is free to use, study, modify, and redistribute under the MIT License, subject to applicable third-party licenses and separate HartBeat OS branding rights.

## Features

- **Multiple platforms:** Supports accessible, authorized content from YouTube, Instagram, and TikTok.
- **Video downloads:** Creates local MP4 files.
- **Audio extraction:** Generates MP3 files for listening, analysis, and transcription.
- **Transcription:** Uses available source captions or optional local Whisper speech recognition.
- **Organized research library:** Creates a separate folder for each video, organized by platform and title.
- **Automatic source detection:** Identifies the supported platform from the video URL.
- **Dark and light appearance:** Supports System, Light, and Dark modes.
- **Native macOS interface:** Built using Swift and SwiftUI.
- **Local processing:** Media processing takes place on your Mac using installed dependencies.

The application does not guarantee that every platform link can be downloaded, that every download will contain a transcript, or that automatic transcription will be error-free.

## Installation — macOS

### Step 1: Install required dependencies

Before installing the application, you'll need Apple's Swift development tools and the required media-processing utilities.

The application uses:

- Xcode Command Line Tools
- Homebrew
- yt-dlp
- FFmpeg and FFprobe
- Deno for supported YouTube extraction
- Optional: whisper.cpp and a compatible speech-recognition model

Follow the [macOS Installation Guide](INSTALL_MAC.md) for the setup commands and dependency verification.

### Step 2: Install HartBeat OS Video Downloader

1. Visit the [GitHub Releases page](https://github.com/HartBeat-OS/video-downloader/releases).
2. Download the latest available macOS release package.
3. Extract the downloaded ZIP file.
4. Open Terminal and run the included `install.command` script using its full path.
5. Follow the installation messages and launch HartBeat OS Video Downloader.

The current installation method builds the application locally using Swift. The installer is not yet a signed or notarized macOS distribution.

**Note:** A GitHub release must be published before the downloadable release package becomes available.

## Using the application

1. Launch HartBeat OS Video Downloader.
2. Paste a supported HTTPS video URL.
3. Select or confirm the destination folder.
4. Click **Download Video + MP3 + Transcript**.
5. Open the generated research folder to view the results.

Depending on source availability and your local transcription setup, the folder can contain:

- `video.mp4`
- `audio.mp3`
- `source-url.txt`
- `captions.srt`
- `transcript.md`
- `transcript-status.txt`

A transcript is produced only when source captions or configured speech recognition succeed.

## Open source and licensing

The HartBeat OS Video Downloader application source code is distributed under the [MIT License](LICENSE).

Copyright © 2026 UpperStatus, Inc.

Developers may use, modify, distribute, and commercially redistribute the MIT-licensed code while complying with its copyright and license notice requirements.

**HartBeat OS names, logos, and other brand assets are not included in the MIT license grant.** See [BRANDING.md](BRANDING.md).

Third-party applications, libraries, and speech-recognition models have their own licenses and usage requirements.

## Responsible use

Download only content you own, are authorized to download, or are otherwise legally permitted to obtain.

Respect copyright, platform terms of service, privacy, authentication requirements, and technical access restrictions. Public availability of a video does not automatically grant permission to download, redistribute, or reuse it.

## Contribute

We welcome constructive participation from the developer community.

You can help by reporting bugs, suggesting enhancements, improving documentation, or proposing source-code improvements through GitHub Issues and Pull Requests.

Future platform support, including Windows, may be considered as development progresses.

## Discover HartBeat OS

This Video Downloader is a small, independent open-source utility from the team behind **HartBeat OS**.

Our broader vision is simple:

**Human imagination drives the vision. AI delivers the execution. People remain in control.**

We believe useful AI should help people turn their ideas into practical results.

### Calling developers, builders, and innovators

HartBeat OS is assembling a community of **1,000 Core Human Architects** to help shape what comes next.

If you enjoy building practical software, exploring artificial intelligence, and collaborating on ambitious technology, we invite you to learn more.

**[Explore HartBeat OS](https://hartbeatos.com)**

**[Discover the CrowdBuild Initiative](https://hartbeatos.com/crowdbuild)**

---

**Built with purpose. Shared with the community.**

*HartBeat OS — Human Intent. AI Execution.*
