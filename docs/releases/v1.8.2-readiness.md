# v1.8.2 stable source release readiness — build 10853

Founder directed finalization of the latest Apple Silicon version and deferral of Intel Mac, Windows and Ubuntu ports. Base RC3 commit 9091d66becb0dcff11bf3eb1a508f966c9d9f4d2 passed the [native Apple Silicon build, automated tests and signature check](https://github.com/HartBeat-OS/knowledge-harvester/actions/runs/51268977650).

## Release gate
- Promote RC3 to stable metadata, no candidate marker, build 10853. Preserve tested runtime behavior. Verify exact bundle, backup-preserving upgrades from supported predecessors and stable reinstall.
- Version-match README, setup, instructions, About, contributor guidance and release notes. Preserve licenses, artwork and prior RC history.
- Run source checks and exact stable native CI before merging the release PR; verify merge tree and stable tag/release. Record evidence in the release PR.
- Founder direction to finalize does not establish successful individual GUI tests, clean install, runtime performance or live update behavior. These require actual Mac testing; do not claim unsupported results.
- Source edition, local ad-hoc signature, no Developer ID/notarized binary; no new service calls, entitlements, paid services or dependencies. Keep all local processing and privacy safeguards. Do not touch Core, Gate 4 or other repositories.

## Platform decision
Intel Mac, Windows and Ubuntu ports are shelved until Apple Silicon quality and reliability have reached founder acceptance and further platform work is explicitly authorized. No schedule or delivery commitment for those ports.

See [release notes](docs/releases/v1.8.2.md), [RC3 acceptance plan](V1.8.2-RC3-TEST-PLAN.md), [prior stable readiness](docs/releases/v1.8.1-readiness.md).
