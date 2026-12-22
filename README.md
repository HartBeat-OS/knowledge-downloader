# HartBeat OS Knowledge Downloader — v1.8.1 RC1

Turn Content Into Intelligence. FREE knowledge capture and local speech transcription for macOS.

Development candidate v1.8.1 RC1 (build 10819) is based on stable v1.8.0. It is not a public stable release. No signed/notarized binary installer is included.

## Features

- URL Video + Audio + Transcript — supported media URLs, source captions or local transcription when available.
- Screen Capture + Audio + Transcript — selected region, complete display or selected window; optional cursor and microphone.
- Local Media — Generate Transcript Only — existing media to a chosen Markdown file.
- Podcast/Radio/System Audio Capture + Transcript — supported Mac audio playback without video or microphone; optional transcription.
- Screenshot — Image Only — full display or selected region, PNG.
- Whisper Transcription Model Manager — select or download a compatible local model.

The compact interface remembers the last action, never starts it automatically, and provides expandable setup, destination, action list and voluntary support footer. The original HartBeat OS logo links to HartBeatOS.com. About displays the installed version/build and checks GitHub for the latest stable public release. It does not install software or accept payments.

## Batch Mode (RC1)
Check **Batch Mode** beside Settings. The main window switches to the collapsible Creator Library workspace. Uncheck to restore all six single-item actions; the last selected action and mode are remembered. Switching modes does not start a job.

- Start with a folder containing media you are authorized to process. Local folder source produces transcripts only and leaves originals intact.
- Experimental authorized YouTube channel Videos tab / playlist scanning and download; at most 100 entries are inspected. Preview first, select items and explicitly start. Full-library coverage, Shorts/Streams tabs, pinned-first and all other platforms are deferred.
- Choose processing order and scope; known dates are sorted, unknown dates follow. Local ordering uses file modification dates, not publishing dates.
- Output: transcript only (default), or remote audio/video bundles. Local Whisper is required. Completed matching outputs are skipped, and per-item receipts and an index preserve provenance.
- Pause/stop after the current item; after restart rescan to skip completed matching outputs. No background auto-resume. See [RC1 test plan and limitations](V1.8.1-RC1-TEST-PLAN.md).

## Setup and documentation

- [Setup & Installation](INSTALL_MAC.md)
- [Instructions](USER_GUIDE.md)
- [About](ABOUT.md)
- [Credits and third-party notices](Resources/ThirdPartyNotices.txt)
- [Original MIT source license](LICENSE)
- [Acceptance tests](V1.8.0-TEST-PLAN.md)
- [Release readiness audit](RELEASE_AUDIT.md)

For this candidate, use the exact source commit supplied by the maintainer. The [official Releases page](https://github.com/HartBeat-OS/knowledge-downloader/releases) remains the stable channel. Extract the candidate source and follow the installation guide. The source is self-contained; no private checkout is required. The build runs automated checks before producing a locally ad-hoc-signed app. No dependencies are installed silently.

Use authorized media only. Verify machine-generated transcripts. All features remain free. Contributions are voluntary; payment routes are not configured.
