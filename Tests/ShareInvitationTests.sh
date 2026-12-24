#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
grep -A12 -F 'Button { openInformation(.shareApp) } label:' main.swift | grep -Fq '.disabled(appBusy)'
grep -A12 -F 'Button { openInformation(.shareApp) } label:' main.swift | grep -Fq 'Image(systemName: "square.and.arrow.up")'
header_share=$(grep -A14 -F 'Button { openInformation(.shareApp) } label:' main.swift)
grep -Fq '.font(.system(size: 24, weight: .medium))' <<< "$header_share"
grep -Fq '.frame(width: 44, height: 44)' <<< "$header_share"
grep -Fq '.padding(.bottom, 8)' <<< "$header_share"
grep -A2 -F '.padding(.bottom, 8)' <<< "$header_share" | grep -Fq 'Link(destination: HarvesterBrand.githubRepository)'
grep -A2 -F '.padding(.bottom, 8)' <<< "$header_share" | grep -Fq 'Text("HartBeat OS\nKnowledge Harvester")'
grep -Fq 'case .shareApp: ShareInvitationView(onClose: onClose)' main.swift
grep -Fq 'Button { onOpen(.shareApp) } label:' main.swift
grep -Fq 'TextEditor(text: Binding(get: { state.message }' ShareInvitationView.swift
grep -Fq 'state.copyMessage()' ShareInvitationView.swift
grep -Fq 'ShareInvitationPolicy.clipboardMessage(message)' ShareInvitationView.swift
grep -Fq 'clipboard.setString(value, forType: .string)' ShareInvitationView.swift
grep -Fq 'Label("Copy Message", systemImage: "doc.on.doc")' ShareInvitationView.swift
grep -Fq 'Share this app with anyone! Click Copy Message, then paste it into a text message, messaging app, or email' ShareInvitationView.swift
! grep -Fq 'Share this app with anyone!' ShareInvitationPolicy.swift
grep -Fq 'Hi there!' ShareInvitationPolicy.swift
grep -Fq 'Download your FREE copy today!' ShareInvitationPolicy.swift
grep -Fq 'Available for Apple Silicon Macs (M1 and newer). Not currently available for Windows or mobile devices.' ShareInvitationPolicy.swift
grep -Fq '\(repository.absoluteString)' ShareInvitationPolicy.swift
grep -Fq '.disabled(ShareInvitationPolicy.clipboardMessage(state.message) == nil)' ShareInvitationView.swift
grep -Fq '.keyboardShortcut(.cancelAction)' ShareInvitationView.swift
grep -Fq '.frame(minHeight: 60, maxHeight: .infinity)' ShareInvitationView.swift
grep -Fq '.layoutPriority(1)' ShareInvitationView.swift
test "$(grep -Fc 'NSPasteboard.general' ShareInvitationView.swift)" = 1
test "$(grep -Fc 'systemImage: "doc.on.doc"' ShareInvitationView.swift)" = 1
! grep -Eq 'Copy Link|Copy Invitation|ShareLink|Link\(destination:|ScrollView \{' ShareInvitationView.swift
! grep -Eq 'URLSession|FileManager|UserDefaults|onAppear|NSWorkspace|Process\(' ShareInvitationView.swift ShareInvitationPolicy.swift
grep -Fq '"$ROOT/ShareInvitationView.swift"' build-mac.sh
grep -Fq '"$ROOT/Tests/ShareInvitationPolicyTests.swift"' build-mac.sh
echo 'Share invitation source policy passed (one explicit copy action, inline URL, no separate sharing controls, fixed footer).'
