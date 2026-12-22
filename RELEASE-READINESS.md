# v1.8.0 release preparation — source edition, build 10818

Release publication status: NOT PUBLISHED as of this preparation commit. The final tag must point to the reviewed, successfully built source. This report supersedes the staging status in RELEASE_AUDIT.md (the RC17 historical audit).

## Founder acceptance
The founder reported working RC17 Instructions/About/Credits; region, full-screen and window recording; audio and transcripts; optional cursor and microphone; system/podcast audio with transcription and audio-only; full-screen and region screenshots; local audio and video transcription. Dedicated model-manager operations, direct URL regression, cancellation/preference edge cases and public positive update check were skipped/unconfirmed. Do not mark those checks passed. RC17 native build log is not available; RC16-WarningFix native warnings-as-errors build log passed. No final macOS GUI or clean installation verification has been performed here.

## Changes
Stable version metadata 1.8.0 build 10818 (no candidate marker), self-contained source build and updated installation entry point, exact-bundle validation, backup-preserving installation and scoped ad-hoc screen permission refresh, updated documentation and changelog. Swift capture/processing/UI source is unchanged from RC17. The original icon/header, MIT license and third-party credits are preserved; the source distribution does not bundle external media/transcription executables or model weights. Branding rights are separate. Codec obligations depend on a user's specific components and distribution; no comprehensive legal clearance is implied.

## History and privacy audit
Four branches, six reachable historical commits, 65 distinct blobs were enumerated before final preparation. 58 distinct text blobs were read and checked for common credential, private-key, personal-path, URL-credential, email and private-network patterns. The single credential-like fixture uses example.com with deliberately fake credentials. Seven binary blobs were retrieved and matched to their Git object hashes: six artwork assets visually inspected, and a one-page archived installation guide reviewed, with anonymous PDF metadata. No real credentials or unrelated Core/client data were identified in the reviewed material. No tags or releases, no existing workflow runs, and no PR comments/reviews were present. This is a bounded review of reachable repository objects and exposed issue/PR records, not a guarantee that every possible secret can be detected. No Core repository settings or content were changed.

## Automated checks
RC17 manifest and original two artwork blob hashes previously verified. Final local metadata, shell syntax and 12 permission decision fixtures verified; no local TCC grants changed. Native macOS compile and Swift test suites require Apple Silicon. A GitHub-hosted standard macOS verification job is provided and expressly disabled while the repo is private; it grants read-only contents access, fetches the exact same-repository commit, and performs no installation or publishing. No paid runner is requested. Final tagged source must follow a successful build, not a skipped job.

## Distribution
Source edition only, not a signed/notarized macOS binary. A Developer ID certificate was not available at the prior check. No dependencies are bundled or silently installed. Fresh installation / upgrade and public update-check behavior remain runtime limitations until verified. No donation payment endpoints configured. Creator Library is a separate future feature.

Founder authorized making this standalone repository public and releasing v1.8.0 on December 21, 2026 (Pacific time), subject to necessary checks. Core and Gate 4 remain untouched.
