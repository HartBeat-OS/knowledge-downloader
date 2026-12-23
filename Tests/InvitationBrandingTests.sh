#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
for copy in \
    'Your Invitation to Build a Better AI Future' \
    'Go Beyond Prompting.' \
    'Feed Your AI with Harvested Knowledge.' \
    'Create Better Anything.' \
    'Good Input = Good Output.' \
    'Harvest. Extract. Organize Knowledge. Empower Your AI.' \
    'We originally created HartBeat OS Knowledge Harvester for ourselves while developing the HartBeat OS Business AI Appliance.' \
    'If it empowered us to build HartBeat OS, imagine what it could empower you to create.' \
    'absolutely FREE' \
    'Our FREE contribution to the world' \
    'From Our FREE App to Our Bigger Vision' \
    'Here is a glimpse of the AI-powered workforce we are building for your business.' \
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
grep -Fq 'HartBeatMissionExample(compact: false, stacked: stacked, onOpenArtwork: onOpenArtwork)' InvitationBranding.swift
grep -Fq 'HartBeatArchitectAttribution(compact: false)' InvitationBranding.swift
grep -Fq 'HartBeatWebsitePaths(compact: false, stacked: stacked)' InvitationBranding.swift
grep -Fq 'position.scrollTo("invitation-top", anchor: .top)' InvitationBranding.swift
grep -Fq '.onReceive(model.$busy) { if $0 { closeAuxiliaryWindows() } }' main.swift
grep -Fq '.onReceive(presentation.$panel) { if $0 != nil { closeAuxiliaryWindows() } }' main.swift
grep -B1 -A2 -F 'presentation.menuExpanded = false' main.swift | grep -Fq 'closeAuxiliaryWindows()'
grep -Fq 'resource: "HartBeatOS-CrowdBuild-Invitation", fileExtension: "jpg"' InvitationBranding.swift
grep -Fq '.resizable().scaledToFit()' InvitationBranding.swift
grep -Fq 'Link(destination: HarvesterBrand.about)' InvitationBranding.swift
grep -Fq 'https://hartbeatos.com/about/' InvitationBranding.swift
grep -Fq 'Button("Close") { onClose() }' InvitationBranding.swift
# Both panels use one fixed header and shared brand statement.
grep -Fq 'HarvesterBrandHeader(onClose: onClose)' InvitationBranding.swift
grep -Fq 'HarvesterBrandHeader(onClose: onClose)' main.swift
grep -Fq 'Text(HarvesterBrand.beyondPrompting)' InvitationBranding.swift
grep -Fq 'Text(HarvesterBrand.feed)' InvitationBranding.swift
grep -Fq 'Text(HarvesterBrand.create)' InvitationBranding.swift
grep -Fq 'Text(HarvesterBrand.principle)' InvitationBranding.swift
grep -Fq 'HarvesterBrandStatement(compact: false)' InvitationBranding.swift
# Standalone Harvester story, philosophy and statement stay together, before the
# separate Business AI Appliance vision and its community/mission illustrations.
harvester_section=$(awk '/private var knowledgeHarvesterSection: some View/{f=1} /private func widerVisionSection/{f=0} f' InvitationBranding.swift)
vision_section=$(awk '/private func widerVisionSection/{f=1} /var body: some View/{f=0} f' InvitationBranding.swift)
for value in harvesterOrigin harvesterNeed harvesterRealization harvesterQuestion harvesterAudience harvesterGift philosophy; do
    grep -Fq "Text(HarvesterBrand.$value)" <<< "$harvester_section"
done
grep -Fq 'HarvesterBrandStatement(compact: false)' <<< "$harvester_section"
! grep -Fq 'InvitationArtworkButton' <<< "$harvester_section"
! grep -Fq 'HarvesterBrandStatement' <<< "$vision_section"
grep -Fq 'InvitationArtworkButton(artwork: .crowdBuild, onOpen: onOpenArtwork)' <<< "$vision_section"
grep -Fq 'HartBeatMissionExample(compact: false, stacked: stacked, onOpenArtwork: onOpenArtwork)' <<< "$vision_section"
grep -Fq 'HartBeat OS Business AI Appliance' <<< "$vision_section"
awk '/^                            knowledgeHarvesterSection$/{first=NR} /^                            Rectangle\(\)\.fill\(HarvesterBrand.gold/{separator=NR} /^                            widerVisionSection\(stacked: stacked\)$/{second=NR} END{exit !(first>0 && first<separator && separator<second)}' InvitationBranding.swift
! grep -Fq 'HarvesterBrand.freeAppMessage' InvitationBranding.swift
grep -Fq 'destination(compact ? "Visit HartBeatOS.com" : "Explore HartBeat OS", audience: "For businesses", url: HarvesterBrand.homepage' InvitationBranding.swift
grep -Fq 'destination("Explore CrowdBuild", audience: "For developers", url: HarvesterBrand.crowdBuild' InvitationBranding.swift

test "$(grep -Fc 'Text(HarvesterBrand.collaboration)' InvitationBranding.swift)" = 1
# Header is above the scroll content, and the motto is between the logo and Close.
brand_header_source() {
    awk '/struct HarvesterBrandHeader: View/{capture=1} /struct HarvesterBrandStatement: View/{capture=0} capture' InvitationBranding.swift
}
brand_header_source | grep -Fq 'HartBeatLogo().frame(width: 225, height: 70)'
brand_header_source | grep -Fq '.fixedSize(horizontal: false, vertical: true)'
brand_header_source | grep -Fq '.multilineTextAlignment(.center)'
! grep -Fq 'Feed Your AI with Knowledge.' InvitationBranding.swift main.swift README.md ABOUT.md USER_GUIDE.md
grep -Fq 'HarvesterBrandStatement(compact: true)' main.swift
grep -Fq 'HartBeatArchitectAttribution(compact: true)' main.swift
grep -Fq 'HartBeatWebsitePaths(compact: true)' main.swift
grep -Fq 'ReleaseUpdateView()' main.swift
grep -Fq 'Copyright © 2026 UpperStatus, Inc.' main.swift
grep -Fq 'Discover Ehsan.ART' main.swift
grep -Fq '"$ROOT/InvitationBranding.swift"' build-mac.sh
printf '%s  %s\n' '660cbcd9e0056ce95aef3a34dfc2078906afd08fe6f9863e8b8a4d5930aeee7a' 'Resources/HartBeatOS-CrowdBuild-Invitation.jpg' | shasum -a 256 -c -
grep -Fq 'static let doersTagline = "Your Skilled AI Doers Army."' InvitationBranding.swift
grep -Fq 'role("Skilled AI Beats", HarvesterBrand.doersTagline' InvitationBranding.swift
grep -Fq 'compactRole("Skilled AI Beats", HarvesterBrand.doersTagline' InvitationBranding.swift
grep -Fq 'if !compact { inAction }' InvitationBranding.swift
grep -Fq 'fileExtension: "webp"' InvitationBranding.swift
grep -Fq 'height: stacked ? 145 : 126' InvitationBranding.swift
grep -Fq '"$ROOT/Tests/InvitationArtworkTests.swift"' build-mac.sh
printf '%s  %s\n' '195f725eb5b41d1961c353739a26149b20fae030e43579e23affa1fac78234f1' 'Resources/HartBeatOS-Genie.webp' | shasum -a 256 -c -
printf '%s  %s\n' '6d221bdbfca03a20c5a06a18b68c35b84dc1f59865ae3fd167f14c98f7993a16' 'Resources/HartBeatOS-Maestro.webp' | shasum -a 256 -c -
printf '%s  %s\n' 'c7f266a97738fa1ab14956d78f5e941baae4e8a8c52b9272d84776ba9848d42d' 'Resources/HartBeatOS-Beats-Army.webp' | shasum -a 256 -c -
printf '%s  %s\n' 'd485ffed9252c8d89dffb44eff61094d9c7547a0b4148c9c39a85e76b20bd990' 'Resources/HartBeatOS-In-Action.webp' | shasum -a 256 -c -
# All five original previews share a native, keyboard-accessible artwork button.
for role in genie maestro beats; do
    grep -Fq "artwork: .$role)" InvitationBranding.swift
done
for artwork in crowdBuild inAction; do
    grep -Fq "InvitationArtworkButton(artwork: .$artwork, onOpen: onOpenArtwork)" InvitationBranding.swift
done
grep -Fq 'InvitationArtworkButton(artwork: artwork, height: stacked ? 145 : 126, onOpen: onOpenArtwork)' InvitationBranding.swift
grep -Fq 'Button { onOpen(artwork) } label:' InvitationBranding.swift
grep -Fq 'CGImageSourceCreateImageAtIndex(source, 0, nil)' InvitationBranding.swift
grep -Fq 'Image(nsImage: image).resizable().interpolation(.high).scaledToFit()' InvitationBranding.swift
grep -Fq 'CGFloat(pixelWidth) / max(1, displayScale)' InvitationBranding.swift
grep -Fq 'CGFloat(pixelHeight) / max(1, displayScale)' InvitationBranding.swift
grep -Fq 'ScrollView([.horizontal, .vertical])' InvitationBranding.swift
grep -Fq 'Text("100%").tag(true)' InvitationBranding.swift
grep -Fq 'Image(systemName: "xmark.circle.fill")' InvitationBranding.swift
grep -Fq 'onClose: { [weak self] in self?.closeArtwork() }' InvitationBranding.swift
grep -Fq 'viewer.makeKeyAndOrderFront(nil)' InvitationBranding.swift
grep -Fq 'func windowWillClose(_ notification: Notification)' InvitationBranding.swift
grep -Fq 'closeArtwork(restoreFocus: false)' InvitationBranding.swift
grep -Fq 'if restoreFocus { focusInvitation() }' InvitationBranding.swift
grep -Fq 'viewer.delegate = self' InvitationBranding.swift
grep -Fq 'invitation.delegate = self' InvitationBranding.swift
echo 'Invitation source, fixed links, bundled artwork, explicit opening, native resizable window, responsive width, scroller gutter, busy-state guard and About checks passed.'
