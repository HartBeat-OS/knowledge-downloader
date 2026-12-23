# v1.8.1 stable source release readiness — build 10849

Founder approved public stable publication following RC30. RC30 source commit 266fecc432aeb4179ae2672430f741e204f51e66 passed the native Apple Silicon build, automated tests and local signature verification ([run 51253165180](https://github.com/HartBeat-OS/knowledge-harvester/actions/runs/51253165180)). Preserve the development and RC history.

## Release gate
- Promote RC30 to stable metadata (no candidate marker). Keep the tested Swift runtime unchanged (except version comment); update exact bundle verification and supported prior-version allowlist, including RC30 and stable reinstall.
- Version-match README, Instructions, About, installer, changelog, release notes. Adapt original founder-approved illustrated invitation for GitHub; explain concept artwork versus actual app capabilities. Add contribution and feedback paths.
- Run source checks and native tests on exact final source, confirm signature and build, review final diff; merge only the approved standalone PR when checks pass. Tag the tree that matches the successful build; publish stable v1.8.1 on GitHub. Record actual build/merge/tag/release evidence in PR #2.
- No claim of clean final GUI installation or positive live app update verification until explicitly tested. Founder approval is acceptance of release, not evidence of every individual manual test.
- Distribution is source edition, local ad-hoc signature only, not Developer ID/notarized. No new remote services, paid features, model weights, external binaries or private data introduced. Trustpilot profile is pending; GitHub Issues enabled. Preserve original copyright, MIT license, third-party credits and separately licensed artwork. Core, Gate 4 and other repositories untouched.

The prior v1.8.0 readiness record is retained [here](docs/releases/v1.8.0-readiness.md). See [v1.8.1 release notes](docs/releases/v1.8.1.md), [release history](CHANGELOG.md) and [RC30 acceptance plan](V1.8.1-RC30-TEST-PLAN.md).
