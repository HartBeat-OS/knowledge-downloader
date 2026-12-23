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
grep -Fq 'Button { invitationWindow.show() } label:' main.swift
test "$(grep -Fc 'invitationWindow.show()' main.swift)" = 1
! grep -Fq 'case .invitation:' main.swift
grep -A14 -F 'Button { invitationWindow.show() } label:' main.swift | grep -Fq '.disabled(appBusy)'
grep -Fq 'styleMask: [.titled, .closable, .miniaturizable, .resizable]' InvitationBranding.swift
grep -Fq 'invitation.isMovable = true' InvitationBranding.swift
grep -Fq 'hosting.sizingOptions = []' InvitationBranding.swift
grep -Fq 'invitation.contentMinSize = NSSize(' InvitationBranding.swift
grep -Fq 'existing.makeKeyAndOrderFront(nil)' InvitationBranding.swift
grep -Fq 'ScrollView(.vertical)' InvitationBranding.swift
grep -Fq '.padding(.trailing, 28)' InvitationBranding.swift
grep -Fq 'let stacked = viewport.size.width < 590' InvitationBranding.swift
grep -Fq 'HartBeatMissionExample(compact: false, stacked: stacked)' InvitationBranding.swift
grep -Fq 'HartBeatArchitectAttribution(compact: false, stacked: stacked)' InvitationBranding.swift
grep -Fq 'HartBeatWebsitePaths(compact: false, stacked: stacked)' InvitationBranding.swift
grep -Fq 'position.scrollTo("invitation-top", anchor: .top)' InvitationBranding.swift
grep -Fq '.onReceive(model.$busy) { if $0 { invitationWindow.close() } }' main.swift
grep -Fq '.onReceive(presentation.$panel) { if $0 != nil { invitationWindow.close() } }' main.swift
grep -B1 -A2 -F 'presentation.menuExpanded = false' main.swift | grep -Fq 'invitationWindow.close()'
grep -Fq 'Bundle.main.url(forResource: "HartBeatOS-CrowdBuild-Invitation", withExtension: "jpg")' InvitationBranding.swift
grep -Fq '.resizable().scaledToFit()' InvitationBranding.swift
grep -Fq 'Link(destination: HarvesterBrand.homepage)' InvitationBranding.swift
grep -Fq 'Button("Close") { onClose() }' InvitationBranding.swift
grep -Fq 'HarvesterBrandStatement(compact: true)' main.swift
grep -Fq 'HartBeatArchitectAttribution(compact: true)' main.swift
grep -Fq 'HartBeatWebsitePaths(compact: true)' main.swift
grep -Fq 'ReleaseUpdateView()' main.swift
grep -Fq 'Copyright © 2026 UpperStatus, Inc.' main.swift
grep -Fq 'Discover Ehsan.ART' main.swift
grep -Fq '"$ROOT/InvitationBranding.swift"' build-mac.sh
printf '%s  %s\n' '660cbcd9e0056ce95aef3a34dfc2078906afd08fe6f9863e8b8a4d5930aeee7a' 'Resources/HartBeatOS-CrowdBuild-Invitation.jpg' | shasum -a 256 -c -
echo 'Invitation source, fixed links, bundled artwork, explicit opening, native resizable window, responsive width, scroller gutter, busy-state guard and About checks passed.'
