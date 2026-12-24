# v1.8.3 stable source release readiness — build 10874

Founder accepted RC20 and approved final stable publication. RC20 commit 13fdabe5907f9601566fed5e255399ecafca64e2 passed the [native Apple Silicon build and signature check](https://github.com/HartBeat-OS/knowledge-harvester/actions/runs/51514423392).

## Release gate
- Promote accepted RC20 to stable metadata (no candidate marker, build 10874); preserve runtime behavior. Verify exact bundle, backup-preserving upgrade from supported predecessors and stable reinstall.
- Version-match README, setup, instructions, About, contributor guidance and release notes; retain license, artwork and RC history.
- Run local source checks and exact stable native CI before merging; verify merge tree and published stable tag/release. Record actual evidence in the release PR.
- Founder acceptance is not independent evidence of every GUI test, clean install, runtime performance or live update. These require actual Mac testing.
- Source edition, local ad-hoc signing, no Developer ID/notarized binary. No new permissions, dependencies, paid services, network behavior, storage migration or media processing changes for stable promotion. No Core, Gate 4 or other repository changes.

## Platform decision
Apple Silicon only. Intel Mac, Windows and Ubuntu remain deferred until founder separately authorizes development.

See [release notes](docs/releases/v1.8.3.md), [RC20 acceptance plan](V1.8.3-RC20-TEST-PLAN.md), [prior stable readiness](docs/releases/v1.8.2-readiness.md).
