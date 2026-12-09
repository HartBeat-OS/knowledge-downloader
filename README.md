# HartBeat OS Knowledge Downloader 1.7.9 — release candidate
Build 10709. Derived from exact archived 1.7.8 source, SHA-256 76568af44c758985c17a9b1cb5c4ca9f719fa034b51a4c3e452f5ef03cba9cba.

- Recognizes ggml-base.bin and other models in common directories; explicit model choice persists in UserDefaults. Auto resets saved selection; environment override remains supported.
- Main window reports detected Whisper CLI, FFmpeg and model; detection does not prove model compatibility.
- Generate Transcript Only selects existing media and a Markdown output using native dialogs; no redownload. Existing transcript-status.txt is retained as historical download receipt, not overwritten by standalone transcription.
- Multilingual models use automatic language detection; English-only model filename selects English. Private unique temporary folder cleaned after transcription.
- Existing caption-first/local fallback preserved; final UI distinguishes caption success, local success and missing transcript. No guarantee against platform rate limiting.
- Source and Info.plist versions updated; existing branding and MIT code license retained. No public release or signing/notarization claim (local ad-hoc signing only).

Syntax parsed on Linux Swift frontend; macOS build and runtime tests pending. See INSTALL_MAC.md. Repository link targets the intended renamed private repository; verify rename before using update links. No release published. Existing bundle identifier, executable name and support directory intentionally retained for compatibility.

## Development checkpoint — December 9, 2026

- Native Apple Silicon compilation passed on MacBook Pro M1 Max.
- Local ad-hoc signature integrity verification passed.
- Gatekeeper rejected candidate launch; runtime acceptance remains pending.
- Apple Developer enrollment and notarization deferred.
- Private development only; no public release authorized.
- Existing v1.7.8 installation must remain protected.
- install.command builds a candidate without installing it.
