# Contributing to HartBeat OS Knowledge Harvester

**Envisioned by One. Built by Many. Used by All.**

Thank you for helping make this free knowledge-harvesting app better. Developers, researchers, content creators and testers are welcome to propose improvements. For the wider AI business orchestration vision, explore [HartBeat OS CrowdBuild](https://hartbeatos.com/crowdbuild/) and [our illustrated invitation](docs/HARTBEAT-OS.md). This repository is the standalone macOS Knowledge Harvester, not the HartBeat OS Core runtime.

## Start here

- Read [Instructions](USER_GUIDE.md), [Setup & Installation](INSTALL_MAC.md) and the [release notes](docs/releases/v1.8.3.md).
- Look for similar [issues](https://github.com/HartBeat-OS/knowledge-harvester/issues) before filing a new one.
- For bugs, describe expected/actual behavior, reproducible steps, exact app version/build, macOS version, Mac chip and relevant tool versions. Include only minimal, sanitized logs and authorized sample media. Never post private URLs, credentials, cookies, client data or personal recordings. GitHub Issues and pull requests are public.
- For features, explain the problem and the proposed user workflow; identify limitations, permissions, offline behavior and likely test cases.

## Build and test a change

1. Fork the repository or use a maintainer-authorized development branch. Keep unrelated changes separate.
2. Use an Apple Silicon Mac with the appropriate macOS SDK; follow the version-matched setup guide.
3. Run `bash build-mac.sh` on a fresh source checkout. Compilation uses warnings as errors; automated Swift and shell tests run before producing the locally signed app. This build does not install into /Applications.
4. Exercise the affected workflows on macOS; record the exact commit, test cases, results and limitations. Include regression tests for policy changes. The [RC20 checklist](V1.8.3-RC20-TEST-PLAN.md) covers URL-mode instructions and ZIP naming; earlier RC plans record other targeted checks.
5. Open a focused pull request against the current development target. Explain changes, evidence, privacy/security impact, dependencies or licensing impact, and any untested paths. Maintainers review changes before inclusion; no merge or release is implied by a submitted PR.

### Design principles

- Keep capture and transcription local where feasible; do not introduce telemetry, cloud dependencies or silent software installation.
- Use explicit consent for capture, clipboard, browser authentication and network actions. Preserve permissions, source files, backups and user settings.
- Keep UI keyboard-accessible, responsive and native. Automated source checks do not substitute for visual and interaction testing.
- Do not bypass media access controls; test with material you own or are authorized to process.
- Keep licenses and provenance intact. Source is [MIT](LICENSE); [branding](BRANDING.md) and [third-party credits](Resources/ThirdPartyNotices.txt) remain separate.
- Do not submit live credentials, tokens, private content, proprietary third-party code or unrelated system internals. If a report involves a security-sensitive vulnerability, avoid public disclosure of exploit details and request an appropriate private contact from maintainers first.

[Star this project](https://github.com/HartBeat-OS/knowledge-harvester) if you'd like to support its development. Stars and feedback are voluntary. Let's build a better AI future together.

## Current platform focus

Apple Silicon macOS is the only supported platform. Intel Mac, Windows and Ubuntu development is deferred until the founder reauthorizes it after Apple Silicon quality and reliability work. Do not start cross-platform implementation as part of this release.
