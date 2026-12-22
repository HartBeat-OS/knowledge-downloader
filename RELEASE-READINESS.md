# v1.8.0 release preparation — 2026-12-21

Status: private RC17 source review, build 10817. Public release NOT PUBLISHED. Main and the HartBeat OS Core repository remain unchanged.

## Founder acceptance evidence
Richard reported the following working on RC17: Instructions/About/Credits; selected-region screen capture with video/audio/transcript; full-screen recording with cursor, audio and transcript; selected-window recording and microphone; podcast/system audio capture with transcript and audio-only; both full-screen and selected-region screenshots; local audio and video transcription. About was observed reporting the private-repository update check as unavailable. These are founder-reported outcomes, not independent QA or a recorded final build.

Founder directed us to skip the remaining functional tests and proceed toward GitHub release. Skipped/unconfirmed: direct URL download regression, dedicated Whisper model-manager operations, preference persistence and cancellation edge cases, positive update-check against an actual accessible stable release. Do not mark these passed. RC17 screenshot established installed candidate/build; the complete RC17 native compiler/test transcript is not in the evidence available here.

## Checks performed
All 33 source-overlay SHA-256 checks passed, including both original branding assets. All 12 shell screen-permission-policy fixtures passed, with no real permissions changed. Installer/build shell syntax checks passed. No fresh macOS build is possible in this workspace. RC16-WarningFix native warnings-as-errors and all then-existing tests passed in the founder-provided log.

## Staging scope
Exact RC17 overlay files (including original MIT license and notices) staged for review; source is still identified as RC17. No changes to capture implementation or release candidate identity. Existing repository files not in the overlay remain for review (including historical install instructions or entry points); do not merge or distribute this branch as-is. This report supersedes only the local staging status in RELEASE_AUDIT.md.

## Remaining release work
- Produce final v1.8.0 metadata and source-build instructions independent of the recovered private checkout; audit legacy installers, verify a final native build and exact artifacts.
- Verify distributable licenses, exact dependencies and artwork terms, repository content/history for secrets and private information before any public visibility change. Current tree staging is not a full history audit.
- No Developer ID signing identity was available on the founder's Mac. Current local builds are ad-hoc signed, not notarized. Preserve user consent and scoped developer permission workaround; decide on source-only release or defer signed distribution.
- Publish a stable release after final readiness and approval. GitHub repository remains private; the About update checker cannot access a public stable release until one exists.
- The Creator Library batch feature remains in v1.8.1 planning, not implemented in this release.

No customer recording data, payment details, or private Core source added. No changes to Gate 4, Core repository, app installation or GitHub visibility.
