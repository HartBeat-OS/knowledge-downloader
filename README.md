# HartBeat OS Knowledge Harvester — v1.8.1 RC30

Harvest. Extract. Organize Knowledge. Empower Your AI. Go Beyond Prompting. Feed Your AI with Harvested Knowledge. Create Better Anything. Good Input = Good Output. FREE knowledge capture and local speech transcription for macOS.

The official repository is [HartBeat-OS/knowledge-harvester](https://github.com/HartBeat-OS/knowledge-harvester). The installer installs the canonical Harvester app and backs up supported previous app bundles. The internal bundle identifier, preference keys and model locations remain unchanged for safe upgrades.

Development candidate v1.8.1 RC30 (build 10848) is based on stable v1.8.0. The compact header includes an original HartBeat OS red, gold and silver multitool illustration, symbolizing the application’s many knowledge harvesting capabilities. RC22 enlarged the illustration by 25% and tilted it 15° clockwise. RC23 made the entire multitool illustration an invitation button, with locally bundled CrowdBuild artwork, refreshed About branding and distinct website links. RC24 made the invitation an independent movable, resizable native window with responsive content and a dedicated scrollbar gutter. RC25 illustrates Genie, Maestro and Skilled AI Beats with the four founder-approved original image files, including HartBeat OS in Action. RC26 makes all five invitation illustrations clickable, with an original-resolution native image viewer, Fit and 100% options, and a dedicated X close control. RC27 places the collaboration motto in the fixed header of both the invitation and About and updates their shared headline to “Go Beyond Prompting. Feed Your AI with Harvested Knowledge. Create Better Anything.” RC28 enlarges the shared invitation/About logo by 25% and opens About, Instructions, Setup & Installation, Software & Dependencies, and Credits & Licenses as independent movable, resizable, scrollable native windows. The About architect attribution opens the HartBeat OS About website. RC29 added the optional review invitation. RC30 makes it platform-neutral: the five unfilled gold stars and Share Feedback button open a local chooser for Trustpilot reviews, GitHub stars and GitHub Issues. The same chooser is accessible from About. Trustpilot opens its homepage until a verified profile is supplied. No rating is displayed, and no feedback is collected or submitted by the app. It is not a public stable release. No signed/notarized binary installer is included.

## Features

- URL Video + Audio + Transcript — supported media URLs, source captions or local transcription when available.
- Screen Capture + Audio + Transcript — selected region, complete display or selected window; optional cursor and microphone. The native menu-bar Stop Capture control has a pulsing red dot and elapsed timer once recording is confirmed; Reduce Motion retains a steady dot.
- Local Media — Generate Transcript Only — existing media to a Markdown transcript inside the fixed library.
- Podcast/Radio/System Audio Capture + Transcript — supported Mac audio playback without video or microphone; optional transcription.
- Screen Shot — full display or selected region; saves independently selected PNG, JPG and/or Intelligent Background Removal (transparent PNG) under Screen Shots; optionally copies the original lossless image to the macOS clipboard regardless of saved format. The Automatically copy screen shot to clipboard checkbox starts unchecked, remembers the last confirmed choice, and leaves existing clipboard contents untouched when off. PNG is initially checked; JPG and background removal are initially unchecked. Choices are remembered. Background removal runs entirely locally with two explicit radio-button modes: Logos/Graphics/Illustrations (default; perimeter-connected matte with edge color recovery), and Photos/People/Objects (Apple Vision plus edge refinement). No extra dependencies, model downloads or image upload. Preserves the original canvas up to 24 million pixels; graphics requires a nearly uniform perimeter and may retain enclosed background-colored gaps. Results are heuristic. A failed derivative does not discard successful originals. When copying is enabled, paste with ⌘V into a compatible app. The capture dialog has an optional Open destination folder after capture checkbox (unchecked initially, remembers the choice); when checked, Finder opens the saved image’s Screen Shots folder after a successful save. Video recordings remain under Screen Capture. Earlier screenshots are left in their existing folders.

**Settings → Whisper Transcription Model Manager** — check model readiness, refresh it, or select/download a compatible local model. Five media actions remain in the main window; a previously selected Whisper action falls back to URL download without starting it.

The compact interface uses full-width, color-coded, numbered disclosure buttons (1 Destination Parent Folder, 2 Direct download setup or Creator Library, 3 Intelligent Visual Knowledge Extraction, 4 optional support). It remembers the last action, never starts it automatically, and provides expandable setup, destination, action list and voluntary support footer. The original HartBeat OS logo links to HartBeatOS.com. About displays the installed version/build and checks GitHub for the latest stable public release. It does not install software or accept payments.

Choose a master folder (default `~/Downloads`). All new saved knowledge goes in its fixed child `HartBeat_OS_Knowledge_Harvester_Library`. Selecting that child uses its parent instead of nesting. Saved custom destinations become master folders; the two former default library names use their parent. Old files and folders are not migrated, renamed or deleted. New remote downloads save `description.txt` and `hashtags.txt` whenever provided by the source; no automatic backfill.

## Illustrated Instructions

Open Instructions from the main window or About for a workflow overview, capture routes, expandable example folder tree showing the current configured library path, file-purpose guide, and visual knowledge package diagram. Click the navigation buttons to jump to each illustration. All help is bundled locally; no web content or added dependencies.

## Batch Mode (RC30)
Check **Batch Mode** beside Settings. The main window switches to the collapsible Creator Library workspace. Uncheck to restore all five single-item actions; the last selected action is remembered; Batch Mode always starts unchecked after a full app quit and relaunch. Switching modes does not start a job.

- Online creator profiles are the default. Experimental authorized YouTube channel Videos tab / playlist and TikTok creator-profile scanning and download; paste a supported profile URL or enter @handle. At most 100 source entries are inspected. Choose the processing order and number of items, preview, then explicitly start. Remaining platforms are visible but marked unavailable for creator batch. Full-library coverage, Shorts/Streams tabs and pinned-first are deferred.
- Local files — transcribe only is an optional source for existing media; originals remain intact. Ordering uses file modification dates rather than publication dates. Known dates are sorted within the inspected set, unknown dates last.
- Output: video + audio + transcript (online default), audio + transcript, or transcript only. Local Whisper is required. Completed matching outputs are skipped, and per-item receipts and an index preserve provenance. New folders use Destination / Platform / Creator name / Video title. Earlier RC1/RC2 folders stay unchanged and are linked from the new index.
- Pause/stop after the current item; after restart rescan to skip completed matching outputs. No background auto-resume. See [batch acceptance and limitations](V1.8.1-RC1-TEST-PLAN.md) and the [RC30 test plan](V1.8.1-RC30-TEST-PLAN.md).

## Intelligent Visual Knowledge Extraction (RC30)

Expand the panel in either Single or Batch Mode, choose one or more existing authorized local videos (up to 20), choose Intelligent, Fixed Interval or Hybrid, and start. Intelligent samples once per second, compares grayscale fingerprints, waits for stable changes and optionally uses Apple's local Vision OCR. Fixed uses the chosen 1–600 second interval; Hybrid does both. JPEG/PNG snapshots have numbered names and actual frame timestamps. Optionally create an AI Knowledge Package ZIP containing only Markdown (transcript, timestamped cues, description and snapshot guide when available), hashtags.txt, source-url.txt and numbered JPEG snapshots. Local PNGs are converted to JPEG for export; raw JSON, SRT, original audio/video and other files stay outside the archive. The ZIP contents and integrity are verified before saving. The original files are untouched, and each run creates a distinct package. Native visual detection is heuristic; short/animated changes can be missed. No cloud vision or Ollama LLM in RC30; automatic post-download extraction is deferred. Limits: 4 hours, 2,000 snapshots per video. See the RC30 test plan.

## Setup and documentation

- [Setup & Installation](INSTALL_MAC.md)
- [Instructions](USER_GUIDE.md)
- [About](ABOUT.md)
- [Credits and third-party notices](Resources/ThirdPartyNotices.txt)
- [Original MIT source license](LICENSE)
- [Acceptance tests](V1.8.0-TEST-PLAN.md)
- [Release readiness audit](RELEASE_AUDIT.md)

Use the [RC30 source branch](https://github.com/HartBeat-OS/knowledge-harvester/tree/1.8.1-RC30). Follow the Git checkout procedure in Setup & Installation and verify the commit against the candidate handoff. The [official Releases page](https://github.com/HartBeat-OS/knowledge-harvester/releases) remains the stable channel. The build runs automated checks before producing a locally ad-hoc-signed app. No dependencies are installed silently.

Use authorized media only. Verify machine-generated transcripts. All features remain free. Contributions are voluntary; payment routes are not configured.
