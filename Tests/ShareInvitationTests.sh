#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
grep -A12 -F 'Button { openInformation(.shareApp) } label:' main.swift | grep -Fq '.disabled(appBusy)'
grep -A12 -F 'Button { openInformation(.shareApp) } label:' main.swift | grep -Fq 'Image(systemName: "square.and.arrow.up")'
grep -Fq 'case .shareApp: ShareInvitationView(onClose: onClose)' main.swift
grep -Fq 'Button { onOpen(.shareApp) } label:' main.swift
grep -Fq 'TextEditor(text: Binding(get: { state.message }' ShareInvitationView.swift
grep -Fq 'state.copy(ShareInvitationPolicy.repository.absoluteString, confirmation: "Link copied.")' ShareInvitationView.swift
grep -Fq 'state.copy(invitation, confirmation: "Invitation and link copied.")' ShareInvitationView.swift
grep -Fq 'Share this app with anyone! Click Copy Invitation & Link, then paste it into a text message, messaging app, or email' ShareInvitationView.swift
! grep -Fq 'Share this app with anyone!' ShareInvitationPolicy.swift
grep -Fq 'ShareLink(item: invitation)' ShareInvitationView.swift
grep -Fq 'ShareInvitationPolicy.invitation(state.message)' ShareInvitationView.swift
grep -Fq 'Link(destination: ShareInvitationPolicy.repository)' ShareInvitationView.swift
grep -Fq '.keyboardShortcut(.cancelAction)' ShareInvitationView.swift
grep -Fq '.padding(.trailing, 28)' ShareInvitationView.swift
test "$(grep -Fc 'NSPasteboard.general' ShareInvitationView.swift)" = 1
! grep -Eq 'URLSession|FileManager|UserDefaults|onAppear|NSWorkspace|Process\(' ShareInvitationView.swift ShareInvitationPolicy.swift
grep -Fq '"$ROOT/ShareInvitationView.swift"' build-mac.sh
grep -Fq '"$ROOT/Tests/ShareInvitationPolicyTests.swift"' build-mac.sh
echo 'Share invitation source policy passed (explicit sharing, clipboard, native window, editing, public destination).'
