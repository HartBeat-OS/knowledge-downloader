#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
for copy in \
    'Your Invitation to Build a Better AI Future' \
    'Feed Your AI with Knowledge.' \
    'Create Better Anything.' \
    'Good Input = Good Output.' \
    'Harvest. Extract. Organize Knowledge. Empower Your AI.' \
    'turn knowledge into valuable AI Feed, and create better anything in the Age of AI.' \
    'Architected by Richard Hart' \
    'Architect 0000 · HartBeat OS, Inc.' \
    'Envisioned by One. Built by Many. Used by All.' \
    'AI Genie' 'AI Maestro' 'Skilled AI Beats' 'Mission: Possible.' \
    'https://hartbeatos.com/' 'https://hartbeatos.com/crowdbuild/'; do
    grep -Fq "$copy" InvitationBranding.swift
done
grep -Fq 'Button { presentation.panel = .invitation } label:' main.swift
test "$(grep -Fc 'presentation.panel = .invitation' main.swift)" = 1
grep -Fq 'case .invitation: KnowledgeInvitationView()' main.swift
grep -A14 -F 'Button { presentation.panel = .invitation } label:' main.swift | grep -Fq '.disabled(appBusy)'
grep -Fq 'Bundle.main.url(forResource: "HartBeatOS-CrowdBuild-Invitation", withExtension: "jpg")' InvitationBranding.swift
grep -Fq '.resizable().scaledToFit()' InvitationBranding.swift
grep -Fq 'Link(destination: HarvesterBrand.homepage)' InvitationBranding.swift
grep -Fq 'Button("Close") { dismiss() }' InvitationBranding.swift
grep -Fq 'HarvesterBrandStatement(compact: true)' main.swift
grep -Fq 'HartBeatArchitectAttribution(compact: true)' main.swift
grep -Fq 'HartBeatWebsitePaths(compact: true)' main.swift
grep -Fq 'ReleaseUpdateView()' main.swift
grep -Fq 'Copyright © 2026 UpperStatus, Inc.' main.swift
grep -Fq 'Discover Ehsan.ART' main.swift
grep -Fq '"$ROOT/InvitationBranding.swift"' build-mac.sh
printf '%s  %s\n' '660cbcd9e0056ce95aef3a34dfc2078906afd08fe6f9863e8b8a4d5930aeee7a' 'Resources/HartBeatOS-CrowdBuild-Invitation.jpg' | shasum -a 256 -c -
echo 'Invitation source, fixed links, bundled artwork, explicit opening, busy-state guard and About checks passed.'
