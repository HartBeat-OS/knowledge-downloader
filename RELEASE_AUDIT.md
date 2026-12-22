# Release readiness audit — RC17 — 2026-12-21
Historical RC17 report. See RELEASE-READINESS.md for the subsequent source-release preparation and current publication status.

## Verified baseline
Richard's RC16-WarningFix (10816) native Mac log showed successful source/hash checks, 12 permission-policy tests, source attribution, geometry/options, warning-as-error compile, arm64 executable, code signature and icon checks, install, and scoped ScreenCapture reset. Richard reported both RC16 screenshot modes and podcast audio/transcript working. This does not constitute RC17 native acceptance.

## RC17 implementation
- Compact main layout, original linked horizontal logo, source dropdown, expandable destination and remembered action list, persistent action colors, Settings, and collapsible voluntary Ehsan.ART footer.
- Offline version-matched Instructions, Setup & Installation and Credits & Licenses, plus read-only dependency diagnostics.
- Bundle-derived version/build and stable-release update checker. Fixed official GitHub endpoint, no credentials/cookies/cache, short timeout, retry, no automatic downloads/installs, no downgrade or prerelease offer. Private repository or absent stable release produces unavailable, not false current.
- No change to capture engines, geometry, source attribution, Whisper manager, app identifier, icon, entitlements or permission decision policy. Same backup-preserving test installation path.
- Original HartBeat-OS MIT license and adapted G-Cap full MIT notice retained. Expanded technology acknowledgments and upstream references. The current build script does not bundle separate media/transcription CLI executables or model weights. Final exact dependency build/component licenses, artwork distribution terms and codec obligations still require release review.
- No verified donation destinations; suggested amounts are informational and Ehsan.ART link only.

## Local verification
Package hashes, plist parsing, shell syntax, prior-engine byte equality, license and logo integrity, and 12 shell permission-policy fixtures are checked before packaging. Swift test sources are included and invoked by build-mac.sh on the Mac; native compilation, rendering and runtime are pending because this environment has no macOS SDK or swiftc.

## Release blockers
Complete V1.8.0-TEST-PLAN.md on the actual Mac, including upgrade/permission, compact UI, both new policy test suites, About, and all capture/transcription paths. Verify a public installation mechanism independent of the private recovery checkout, actual release repository visibility and release tag, final distributable contents, required upstream licenses, supported Mac configurations, signing/notarization and Gatekeeper behavior. Keep user consent for screen/audio/microphone. Do not characterize ad-hoc development signing as a notarized distribution.
Obtain explicit founder acceptance before publishing final release. Remove RC marker from final bundle only in the approved final release preparation, rerun build and tests. No core repository or Gate 4 changes.
