# HartBeat OS Knowledge Harvester

<a href="https://hartbeatos.com/"><img src="Resources/HartBeatOS-Header.png" alt="HartBeat OS — Your Business AI Operating System" width="360"></a>

**Go Beyond Prompting. Feed Your AI with Harvested Knowledge. Create Better Anything.**

**Good Input = Good Output.**

Harvest. Extract. Organize Knowledge. Empower Your AI.

A free knowledge-capture tool for developers, researchers, content creators and AI builders. Turn authorized videos, audio, screenshots and visual material into organized, reusable knowledge for your AI workflows. An indispensable tool to harvest, extract and organize knowledge — empowering you and your AI to create better anything.

**Public stable release: v1.8.3 · build 10874 · Apple Silicon · source edition**

**Development candidate: v1.8.4 RC8 · build 10882.** The Whisper Model Manager is now a separate movable, resizable window with vertically scrolling content, a pinned action/Close area and display-change fitting. New output uses human-readable names with Finder-style numbered collisions, retains source IDs as provenance, and includes original MP3/AIFF speech samples for [Test Your Installation](INSTALL_MAC.md#test-your-installation). The Whisper Model Manager now keeps optional automatic discovery and existing-file selection under collapsed Advanced Options; successful Verify & Use Model returns to Settings, and Close dismisses without applying an unconfirmed selection. Colored section headers (including Batch Mode) and all six action buttons now transition their own color on hover, preserving the existing color coding and label contrast. Lime URL Video and orange Podcast/Radio/System Audio now use more pronounced, deeper hover shades with black labels; their normal colors and the other four action hover states remain unchanged. No new outlines or movement. Settings, Change/Close, Instructions, About, Choose…, Paste/Clear and the platform selector now transition the button fill to gold on hover, with no separate highlight box. This branch adds the shared gold hover highlight to the main HartBeat OS logo and makes the application name a direct link to the public GitHub repository. The logo continues to open HartBeatOS.com. The candidate is for testing, not a new stable release.

[What's new in v1.8.3](docs/releases/v1.8.3.md): a clearer, action-specific workflow with six contextual How It Works guides; the Intelligent Video Frame Harvester with optional automatic Step 3, local video harvesting and remembered Finder opening; the knowledge-only AI Knowledge Feed Package ZIP; measured processing progress and estimated human time saved; improved header controls and a distinct origin story for the FREE app and the broader HartBeat OS Business AI Appliance.

New in v1.8.2: share the FREE app with an editable invitation, greeting, Apple Silicon compatibility note and visible public GitHub link. One Copy Message button copies exactly the displayed text; no automatic send or clipboard change until requested. See the [release notes](docs/releases/v1.8.2.md).

[Download / releases](https://github.com/HartBeat-OS/knowledge-harvester/releases/latest) · [Setup & installation](INSTALL_MAC.md) · [Instructions](USER_GUIDE.md) · [About](ABOUT.md) · [Contribute](CONTRIBUTING.md)

## Your knowledge-harvesting multitool

<img align="right" src="Resources/HartBeatOS-KnowledgeMultitool.png" width="108" alt="HartBeat OS red, gold and silver multitool illustration">

| Tool | What it does |
|---|---|
| URL Video + Audio + Transcript | Extract supported authorized media, available captions and local speech transcripts. |
| Screen Capture + Audio + Transcript | Record a display, selected region or window with optional cursor and microphone. A pulsing red recording dot and elapsed timer confirm recording has started. |
| Local Media — Generate Transcript Only | Transcribe an existing audio/video file without replacing the original. |
| Podcast/Radio/System Audio Capture + Transcript | Record supported system playback without video or microphone; optionally transcribe it. |
| Screen Shot | Save PNG, JPG or transparent PNG; independently opt in to clipboard copying or opening the saved folder. |
| Creator Library (Batch Mode) | Preview and process selected creator videos or local media; retain source metadata, indexes and progress. |
| Local Video — Intelligent Frame Harvester | Select existing videos; generate numbered snapshots and an optional AI Knowledge Feed Package ZIP. Step 3 is also available with video-producing actions and can run automatically if enabled. |

### What makes Knowledge Harvester useful

- **Local intelligent background removal:** Logos, Graphics & Illustrations (default) and Photos, People & Objects. No paid service, image upload or additional model download. Results are heuristic: enclosed gaps, complex edges or similar colors can require manual cleanup. Preserve an original PNG/JPG when needed.
- **Creator Library:** Experimental authorized YouTube channel/playlist and TikTok creator-profile discovery (up to 100 inspected entries); local folder transcription; preview, select, pause and resume via verified completed outputs. Other platforms are not supported for batch. Source descriptions/hashtags are retained where available.
- **Intelligent Video Frame Harvester:** Choose Intelligent, Fixed Interval or Hybrid for up to 20 existing local videos, optional Apple Vision OCR and local timestamped Whisper transcription. The knowledge-only ZIP contains available Markdown, hashtags/source URL text and numbered JPEGs, not raw MP4/MP3, JSON or SRT. Heuristic detection can miss short/subtle changes; up to 4 hours and 2,000 snapshots per video.
- **Organized output:** One fixed child library inside your chosen Destination Parent Folder. New captures and downloads use readable, source-aware folders. Existing media and older library folders are not migrated, renamed or deleted.
- **Native controls:** Compact full-width sections, optional screenshot clipboard copy, local Whisper Transcription Model Manager in Settings, illustrated instructions, independent resizable help windows, full-size invitation artwork and voluntary feedback. The offline How It Works window explains visual frame extraction, and a pinned processing panel shows live elapsed time and estimates only from measured stage progress.

### Go Beyond Prompting: Feed Your AI with Visual Knowledge

Many AI systems cannot accept video directly, and even video-capable models can have duration, context, file-size and token limits. Use your local computer to prepare a reusable visual knowledge package locally without using provider tokens for frame extraction, OCR or local Whisper transcription. Supply your prompt, the relevant timestamped transcript when speech is available, and the selected images to a compatible multimodal AI. Silent reels and slide-only videos can be useful even without a transcript. The optional AI Knowledge Feed Package ZIP (AI-Knowledge-Feed-Package.zip) bundles every saved frame as a timestamped JPEG, available transcripts and source information, and a Markdown index in one archive per video. Upload it if your AI accepts ZIP files, or unzip it and choose the inputs your AI supports. External AI analysis can still consume provider tokens or incur fees. Improved output and token savings are not guaranteed; verify the extracted material against the original.

## Build and install

Apple Silicon Mac required. Intel Mac, Windows and Ubuntu ports are deferred while we focus on quality and reliability on the existing platform. No mobile version is available. macOS 15+ is recommended for all features; some non-capture workflows support macOS 13+, system audio capture requires macOS 14.2+. Install Xcode Command Line Tools and the optional media/transcription tools that you need, following [Setup & Installation](INSTALL_MAC.md). Local Whisper requires a compatible CLI and model; screenshots do not require those tools.

Quit previous app copies. Use a fresh checkout of the public stable tag v1.8.3 (or follow the [candidate setup](INSTALL_MAC.md) for RC8 testing):

```bash
git clone --branch v1.8.3 --single-branch \
  https://github.com/HartBeat-OS/knowledge-harvester.git
cd knowledge-harvester
bash build-mac.sh && bash install-mac.sh --install
```

The build runs automated tests and verifies the locally ad-hoc-signed application. The installer backs up supported old copies and installs the canonical app in /Applications. No dependencies are silently installed; no Developer ID-signed or notarized binary is distributed. Do not use sudo or disable macOS security. Review the scripts before running them. Approve only the requested macOS permissions when needed.

## Harvest, extract and organize

1. Set the **Destination Parent Folder** (default Downloads).
2. Pick one of the six single-item actions or enable **Batch Mode**. Start explicitly.
3. Inspect the results inside `HartBeat_OS_Knowledge_Harvester_Library`.
4. For existing videos, generate an optional **AI Knowledge Feed Package** to feed your preferred AI, with source provenance and reviewed transcripts.
5. Open **Instructions** for illustrated workflows, or [read the complete guide](USER_GUIDE.md).

Example creator-library output (files depend on source, selected outputs and successful processing):

```text
HartBeat_OS_Knowledge_Harvester_Library/
├── YouTube/
│   └── Creator Name/
│       └── Video Title/
│           ├── video.mp4
│           ├── audio.mp3
│           ├── transcript.md
│           ├── description.txt
│           ├── hashtags.txt
│           ├── source-url.txt
│           └── AI Knowledge Package/
│               └── AI-Knowledge-Feed-Package.zip
├── Screen Capture/
├── Audio Captures/
├── Screen Shots/
├── Local Media/
└── Visual Knowledge/
```

The app is local-first, not internet-free: download URLs, optional upstream tools/models, release checks and links may use the network. No cloud transcription or paid image-removal API is required. Use authorized media, respect access controls and privacy, and verify machine-generated outputs.

## Your Invitation to Build a Better AI Future

**Envisioned by One. Built by Many. Used by All.**

[![HartBeat OS CrowdBuild — a community building a better AI future](Resources/HartBeatOS-CrowdBuild-Invitation.jpg)](docs/HARTBEAT-OS.md)

Discover HartBeat OS — the Swiss Army Knife for Business AI. Imagine saying “Hey Genie, I need 50 new qualified leads for my sales team by tomorrow.” In the wider HartBeat OS vision, **AI Genie** is your concierge, **AI Maestro** plans and orchestrates the mission, and **Skilled AI Beats** — your skilled AI doers army — bring it to life. **Mission: Possible.**

This is an invitation to help build the envisioned AI workforce, not a claim that Genie, Maestro or Beats are implemented in Knowledge Harvester.

[Explore the illustrated invitation](docs/HARTBEAT-OS.md) · [Explore HartBeat OS — for businesses](https://hartbeatos.com/) · [Explore CrowdBuild — for developers](https://hartbeatos.com/crowdbuild/)

[Architected by Richard Hart — Architect 0000 · HartBeat OS, Inc.](https://hartbeatos.com/about/)

## Share feedback and contribute

- [Star this repository](https://github.com/HartBeat-OS/knowledge-harvester) if you wish to support or bookmark the project.
- [Report a bug or suggest a feature](https://github.com/HartBeat-OS/knowledge-harvester/issues). Include the version/build, macOS version, hardware and reproducible steps; remove private data.
- [Contributing guide](CONTRIBUTING.md): development, tests, scope and how to propose changes. [CrowdBuild](https://hartbeatos.com/crowdbuild/) is the broader HartBeat OS developer initiative.
- Choose Share Feedback in the app for GitHub or Trustpilot. The Trustpilot link is a temporary homepage until a verified profile is linked; no rating or review is collected by the app.

## Documentation and licenses

[Instructions](USER_GUIDE.md) · [Setup & Installation](INSTALL_MAC.md) · [About](ABOUT.md) · [Changelog](CHANGELOG.md) · [Release notes](docs/releases/v1.8.3.md) · [Release readiness](RELEASE-READINESS.md) · [Credits & Licenses](Resources/ThirdPartyNotices.txt)

Application source: [MIT license](LICENSE). HartBeat OS names, logo and artwork have separate [branding rights](BRANDING.md). Third-party technologies retain their own licenses. All app features remain free; no donation payment endpoints are configured.
