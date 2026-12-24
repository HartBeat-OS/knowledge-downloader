# HartBeat OS Knowledge Harvester

<a href="https://hartbeatos.com/"><img src="Resources/HartBeatOS-Header.png" alt="HartBeat OS — Your Business AI Operating System" width="360"></a>

**Go Beyond Prompting. Feed Your AI with Harvested Knowledge. Create Better Anything.**

**Good Input = Good Output.**

Harvest. Extract. Organize Knowledge. Empower Your AI.

A free knowledge-capture tool for developers, researchers, content creators and AI builders. Turn authorized videos, audio, screenshots and visual material into organized, reusable knowledge for your AI workflows. An indispensable tool to harvest, extract and organize knowledge — empowering you and your AI to create better anything.

**Development candidate: v1.8.3 RC20 · build 10873 · Apple Silicon · source edition**

Public stable release remains [v1.8.2](https://github.com/HartBeat-OS/knowledge-harvester/releases/tag/v1.8.2). RC20 clarifies the URL Video instruction to paste the video URL in Step 2, then click the action, and names new ZIP exports AI-Knowledge-Feed-Package.zip without changing contents or older packages. RC19 adds a remembered, initially checked Step 3 option to open completed output in Finder, including the media folder after automatic harvesting and one library opening after a completed video batch. RC18 clarifies the selected action caption with Click/tap on the button below, using the Step 2 prefix when there is no separate setup panel. RC17 shows Direct download setup and Video URL only for URL video downloads; other single actions use a numbered action area, with the automatic Step 3 toggle retained beneath Screen Capture. New recordings begin without a source URL unless the user explicitly accepts a failed-download fallback, which supplies only the failed URL. Batch Mode is unchanged. RC16 standardizes the Intelligent Video Frame Harvester name, Harvest Video Frames command, help, instructions and status wording without changing its processing. RC15 places the local video frame guide beneath Change to match the other five Single Mode actions; contextual Step 3 help remains for download, screen recording and Batch Mode. RC14 adds contextual How It Works for Screen Capture, Podcast/Radio/System Audio Capture, and Screen Shot. RC13 adds contextual How It Works for URL Video + Audio + Transcript. RC12 adds contextual How It Works help for local media transcription, formats, and output. RC11 clarifies automatic Step 3 wording in Single and Batch Mode. RC10 optically centers the multitool hover target and restores a single-line Batch Mode label. RC9 refines the three header hover targets and clarifies parent-folder wording. RC8 adds contextual Step 3, an opt-in remembered automatic post-video workflow in Single and Batch Mode, a dedicated local video frame extraction action, and an unnumbered branded donation footer. RC7 clarified the then-current visual extraction section and action labels (superseded by RC16). RC6 uses platform-neutral product language while preserving current Apple Silicon requirements. RC5 explains why local visual knowledge preparation can enrich AI prompts and avoid provider token usage during extraction, including silent and slide-only videos. RC4 expanded the offline How It Works guide with sample-versus-save counts, an illustrative hands-on time comparison and sensitivity guidance. The live timer shows a stage-only estimated human time saving for measured visual analysis and transcription, compared with 1× playback. RC3 added the native How It Works visual extraction guide plus shared live elapsed time and measurement-based stage progress across download, transcription, recording post-processing, Batch Mode, visual extraction and Whisper model installation.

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

Quit previous app copies. For RC20 testing, use a fresh checkout of the development branch 1.8.3-RC20. For stable use, select the public v1.8.2 tag instead:

```bash
git clone --branch 1.8.3-RC20 --single-branch \
  https://github.com/HartBeat-OS/knowledge-harvester.git
cd knowledge-harvester
bash build-mac.sh && bash install-mac.sh --install
```

The build runs automated tests and verifies the locally ad-hoc-signed application. The installer backs up supported old copies and installs the canonical app in /Applications. No dependencies are silently installed; no Developer ID-signed or notarized binary is distributed. Do not use sudo or disable macOS security. Review the scripts before running them. Approve only the requested macOS permissions when needed.

## Harvest, extract and organize

1. Set the **Destination Parent Folder** (default Downloads).
2. Pick one of the five single-item actions or enable **Batch Mode**. Start explicitly.
3. Inspect the results inside `HartBeat_OS_Knowledge_Harvester_Library`.
4. For existing videos, generate an optional **AI Knowledge Package** to feed your preferred AI, with source provenance and reviewed transcripts.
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

[Instructions](USER_GUIDE.md) · [Setup & Installation](INSTALL_MAC.md) · [About](ABOUT.md) · [Changelog](CHANGELOG.md) · [Release notes](docs/releases/v1.8.2.md) · [Release readiness](RELEASE-READINESS.md) · [Credits & Licenses](Resources/ThirdPartyNotices.txt)

Application source: [MIT license](LICENSE). HartBeat OS names, logo and artwork have separate [branding rights](BRANDING.md). Third-party technologies retain their own licenses. All app features remain free; no donation payment endpoints are configured.
