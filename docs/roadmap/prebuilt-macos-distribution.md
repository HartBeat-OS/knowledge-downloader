# Approved next milestone: Knowledge Harvester User Edition

**Decision — December 25, 2026:** Richard Hart approved the prebuilt DMG and no-Terminal end-user setup, following completion and acceptance of v1.8.4 RC8. Tracking: [#39](https://github.com/HartBeat-OS/knowledge-harvester/issues/39), [RC8 draft PR #38](https://github.com/HartBeat-OS/knowledge-harvester/pull/38).

**Status:** Approved plan, not implemented or released. RC8 build 10882 passed native CI; interactive acceptance remains pending. Public stable v1.8.3 build 10874 is still a source-only edition. No changes to the RC8 build, stable main, tags, production or HartBeat OS Core Gate 4. Scope: standalone, free Apple Silicon macOS application.

## Product outcome

Offer two editions from official GitHub Releases:

- **User Edition:** a versioned Developer ID-signed, notarized and stapled DMG, with a self-contained application and audited runtime tools or consented in-app acquisition where required. End users do not type commands, install a development environment, modify PATH or install a global package manager.
- **Developer Edition:** MIT-licensed project source and reproducible source build instructions, contribution pathway and existing developer dependency options. Preserve license/branding boundaries and existing installation/upgrade paths.

Expected first-run flow: download official DMG, verify/distribute through normal macOS safeguards, drag the app to Applications (normal administrator authorization may be required on a managed Mac; evaluate a user-local Applications option), open, review readiness in Settings, choose/approve a Whisper model if transcription is needed, then Test Your Installation with bundled original sample media. Existing users retain their chosen library, settings and model files. No automatic model/tool download, background upgrade, account sign-in, forced permissions, or telemetry. Offline local workflows should function after the needed tools/model are present; URL workflows and first-time approved downloads require network.

## Dependency plan (artifact selection and licensing review pending)

| Component | User Edition plan | Required release evidence |
|---|---|---|
| yt-dlp | Prefer pinned ARM64 self-contained executable and necessary runtime; explicit, verified in-app update path if needed for platform changes | Upstream release, hash/signature, exact packaging and transitive licenses, URL and captions test |
| ffmpeg / ffprobe | Bundle compatible audited builds with needed encoders, decoders, and libraries | Exact build flags, dependency inventory, license texts and corresponding source obligations; codec/patent review; local audio/video and frame tests |
| Deno | Bundle pinned compatible ARM64 runtime with needed EJS components; inspect network requirements, pin/review JS packages | Version, checksums, runtime and dependency notices, source and extraction tests |
| whisper-cli (whisper.cpp) | Bundle compatible ARM64 inference executable and required libraries; verify CPU/GPU behavior on supported devices | Version, model compatibility, licenses, checksums, actual local transcription; fallback when hardware acceleration unavailable |
| Whisper model files | Keep in-app consented model selection/download and SHA-256 verification; do not ship every model by default. Evaluate separately whether including a small offline test model justifies the DMG size and licensing requirements | Version/revision/hash, model license, free disk and RAM checks, test transcript; existing models retained |
| Git, CLT, Homebrew, developer Python | Build/release environment only; no user prerequisite. A self-contained approved yt-dlp runtime may include its own Python components | Fresh VM sample and URL workflows succeed with none of these tools installed |

Do not assume that the HartBeat OS MIT license grants rights to all third-party artifacts. Upstream FFmpeg licensing depends on configuration, including GPL-enabled code and libraries; obligations and codec rights depend on the exact distribution. yt-dlp source and packaged executables can have different license terms. See [FFmpeg legal guidance](https://ffmpeg.org/legal.html), [yt-dlp licensing](https://github.com/yt-dlp/yt-dlp#licensing), [Deno license](https://github.com/denoland/deno/blob/main/LICENSE.md), [whisper.cpp license](https://github.com/ggml-org/whisper.cpp/blob/master/LICENSE), and existing Resources/ThirdPartyNotices.txt. Complete legal/licensing and artifact provenance review before redistribution; where bundling is not authorized, design an explicit GUI-only approved acquisition, not an instruction to run commands. No release if required tools cannot lawfully and safely be provided. Thank and credit all upstream contributors.

## Engineering sequence — after RC8 acceptance

1. Audit current tool lookup paths and every process launch; choose reproducible, pinned Apple Silicon runtime artifacts, exact versions, transitive libraries and source/notice obligations. Produce a dependency manifest/SBOM including hashes and license/provenance records. Review minimum macOS compatibility per feature.
2. Centralize dependency resolution to prefer verified bundled tools by absolute path in a read-only signed app; keep explicit, compatible source-edition external tool lookup. Avoid PATH substitution and never silently execute arbitrary locally discovered binaries. For separately acquired approved tools, use an app-owned Application Support location, atomically stage and verify integrity/signature before activation, preserve prior known-good versions, never mutate signed app contents. No sudo, shell download-and-execute, or global Homebrew changes. Show origin, version, readiness and safe repair/update controls in Settings → Software & Dependencies; explicitly approve download size/source and failures. Respect local file privacy and browser auth consent; no secret capture or upload.
3. Establish an authorized secure macOS release environment. Build exact approved commit, run automated tests, sign appropriate nested code first then the app and distribution using an authorized Developer ID identity, hardened runtime/least-privilege entitlements, submit for notarization, staple tickets and verify Gatekeeper assessments. No private signing key/credentials in source, logs, public issues or artifacts. Enrollment/certificate/credential provisioning remains a founder-controlled step; no spending or credential handling beyond explicit authorization.
4. Package versioned DMG with Applications shortcut, release notes, checksums, acknowledgments and license/corresponding-source materials or compliant source availability. Publish only verified immutable artifacts from approved release commit after founder acceptance. Keep developer edition available. See [Apple distribution](https://developer.apple.com/macos/distribution/) and [GitHub Releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases). No Apple security bypass.
5. Update README, Setup & Installation, Instructions, About, Software & Dependencies, Credits & Licenses, release guide and support troubleshooting. Mark old source commands as developer/source edition only; remove them from end-user workflow, but retain audited developer documentation.

## Release acceptance — no Terminal is a test criterion

- On a fresh Apple Silicon VM with no CLT, Git, Homebrew or separately installed Python/runtime: download/open signed DMG using Finder, verify normal macOS trust/permission flow, launch as a standard user, resolve dependencies and select model through GUI. Local transcription from bundled MP3 and AIFF must produce meaningful transcripts and numbered folders. Check offline after tools/model are available; no silent downloads or external LLM requirement.
- Authorized supported URL video/audio/captions, local media transcription, screen screenshot/recording and system audio, frame harvesting and package output; preserve privacy and original files. Exercise duplicate names, model selection, small-display scrollable Settings/help, dependency failures/repair, upgrade/rollback, paths containing spaces and missing network.
- Physical MacBook Pro M1 plus supported macOS version matrix; test without relying on developer environment. Check actual signed DMG file, app identity and nested executables, hashes, notarization/stapled ticket, license inventory, dependency health and user-controlled updates. No false claim that all platform extraction works indefinitely.
- Verify existing source workflows remain supported. Founder approves release and exact artifact; document failures and known limitations. If any release gate fails, retain the source edition and do not publish an unverified User Edition.

## Current handoff

Approved roadmap recorded on December 25, 2026. No software, certificate, DMG or runtime bundles created as part of this documentation-only task. Finish RC8 interactive acceptance first; then carry this issue and roadmap into the next development branch. Existing development and release governance remain intact.
