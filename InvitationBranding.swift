import SwiftUI
import AppKit

// The invitation is bundled artwork and native text; no remote content is
// loaded. These destinations were checked against the live public website.
enum HarvesterBrand {
    static let homepage = URL(string: "https://hartbeatos.com/")!
    static let crowdBuild = URL(string: "https://hartbeatos.com/crowdbuild/")!
    static let invitationTitle = "Your Invitation to Build a Better AI Future"
    static let feed = "Feed Your AI with Knowledge."
    static let create = "Create Better Anything."
    static let principle = "Good Input = Good Output."
    static let philosophy = "Harvest. Extract. Organize Knowledge. Empower Your AI."
    static let description = "An indispensable tool to harvest, extract, and organize knowledge — empowering you and your AI to create better anything."
    static let mission = "“Hey Genie, I need 50 new qualified leads for my sales team by tomorrow.”"
    static let attribution = "Architected by Richard Hart"
    static let architect = "Architect 0000 · HartBeat OS, Inc."
    static let collaboration = "Envisioned by One. Built by Many. Used by All."
    static let developerInvitation = "Developers worldwide are invited to explore our CrowdBuild initiative and help shape the future of AI."
    static let freeAppMessage = "We created this FREE app to help developers, researchers, and content creators worldwide save time, turn knowledge into valuable AI Feed, and create better anything in the Age of AI."

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.94, green: 0.78, blue: 0.48) : Color(red: 0.43, green: 0.28, blue: 0.08)
    }
    static let gold = Color(red: 0.91, green: 0.73, blue: 0.41)
}

// Native Button/Link remains responsible for keyboard, click and accessibility.
// Observed presentation avoids the SDK-dependent State macro.
@MainActor
private final class BrandHover: ObservableObject {
    @Published var active = false
}

@MainActor
struct InvitationHotSurface: ViewModifier {
    @Environment(\.isEnabled) private var enabled
    @StateObject private var hover = BrandHover()

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .background(RoundedRectangle(cornerRadius: 9).fill(HarvesterBrand.gold.opacity(hover.active && enabled ? 0.12 : 0)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(HarvesterBrand.gold.opacity(hover.active && enabled ? 0.8 : 0), lineWidth: 1).allowsHitTesting(false))
            .onHover { inside in
                hover.active = inside && enabled
                if hover.active { NSCursor.pointingHand.set() }
                else { NSCursor.arrow.set() }
            }
            .onDisappear {
                if hover.active { NSCursor.arrow.set() }
                hover.active = false
            }
    }
}

@MainActor
struct HarvesterBrandStatement: View {
    @Environment(\.colorScheme) private var scheme
    let compact: Bool

    var body: some View {
        VStack(alignment: compact ? .center : .leading, spacing: 4) {
            Text(HarvesterBrand.feed).font(.system(size: compact ? 24 : 28, weight: .bold))
                .foregroundStyle(HarvesterBrand.accent(scheme))
            Text(HarvesterBrand.create).font(.system(size: compact ? 24 : 28, weight: .bold))
            Text(HarvesterBrand.principle).font(.headline)
        }
        .multilineTextAlignment(compact ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: compact ? .center : .leading)
        .accessibilityElement(children: .combine)
    }
}

@MainActor
struct HartBeatMissionExample: View {
    @Environment(\.colorScheme) private var scheme
    let compact: Bool

    private var accent: Color { HarvesterBrand.accent(scheme) }

    private func role(_ title: String, _ subtitle: String, _ detail: String) -> some View {
        VStack(spacing: 5) {
            Text(title).font(.headline).foregroundStyle(accent)
            Text(subtitle).font(.caption).foregroundStyle(.secondary)
            Text(detail).font(.callout).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 88)
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.secondary.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.secondary.opacity(0.28), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func compactRole(_ title: String, _ detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title).font(.callout.bold()).foregroundStyle(accent).frame(width: 116, alignment: .leading)
            Text(detail).font(.callout).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }.accessibilityElement(children: .combine)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if compact {
                Text("The HartBeat OS vision").font(.headline).foregroundStyle(accent)
            } else {
                Text("Here is a glimpse of the AI workforce we are building for your business.").foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 5) {
                if !compact { Text("IMAGINE SAYING").font(.caption.bold()).foregroundStyle(accent) }
                Text(HarvesterBrand.mission).font(.callout).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(compact ? 0 : 12)
            .background(RoundedRectangle(cornerRadius: 8).fill(HarvesterBrand.gold.opacity(compact ? 0 : 0.08)))
            if compact {
                Divider()
                compactRole("AI Genie", "Your AI Concierge. “Your wish is my command.”")
                compactRole("AI Maestro", "Your AI Orchestrator. Coordinates the mission.")
                compactRole("Skilled AI Beats", "Your AI Workforce. Bring it to life.")
            } else {
                HStack(alignment: .center, spacing: 6) {
                    role("AI Genie", "Your AI Concierge", "“Your wish is my command.”")
                    Image(systemName: "arrow.right").foregroundStyle(accent).accessibilityHidden(true)
                    role("AI Maestro", "Your AI Orchestrator", "Plans and coordinates your business mission.")
                    Image(systemName: "arrow.right").foregroundStyle(accent).accessibilityHidden(true)
                    role("Skilled AI Beats", "Your AI Workforce", "Apply specialized Skills to bring it to life.")
                }
            }
            VStack(spacing: 4) {
                Text("Mission: Possible.").font(.title2.bold()).foregroundStyle(accent)
                if !compact { Text("Your wish. Our AI workforce. Coordinated execution.").font(.caption).foregroundStyle(.secondary) }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(compact ? 14 : 0)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(compact ? 0.07 : 0)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(HarvesterBrand.gold.opacity(compact ? 0.40 : 0), lineWidth: 1))
    }
}

@MainActor
struct HartBeatArchitectAttribution: View {
    @Environment(\.colorScheme) private var scheme
    let compact: Bool

    private var attributionLink: some View {
        Link(destination: HarvesterBrand.homepage) {
            VStack(alignment: compact ? .center : .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text(HarvesterBrand.attribution).font(.headline)
                    Image(systemName: "arrow.up.right").font(.caption.bold()).accessibilityHidden(true)
                }
                Text(HarvesterBrand.architect).font(.caption)
            }
            .foregroundStyle(HarvesterBrand.accent(scheme))
            .frame(maxWidth: .infinity, alignment: compact ? .center : .leading)
            .padding(8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(InvitationHotSurface())
        .help("Visit HartBeatOS.com")
        .accessibilityLabel(HarvesterBrand.attribution + ", " + HarvesterBrand.architect)
    }

    var body: some View {
        VStack(alignment: compact ? .center : .leading, spacing: 9) {
            if compact {
                VStack(spacing: 6) {
                    attributionLink
                    Text(HarvesterBrand.collaboration).font(.headline).multilineTextAlignment(.center)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 10).fill(HarvesterBrand.gold.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(HarvesterBrand.gold.opacity(0.40), lineWidth: 1))
            } else {
                HStack(alignment: .center, spacing: 10) {
                    attributionLink
                    Text("Envisioned by One.\nBuilt by Many.\nUsed by All.").font(.headline).multilineTextAlignment(.trailing)
                }
            }
            Text(HarvesterBrand.developerInvitation).font(.callout).foregroundStyle(.secondary)
                .multilineTextAlignment(compact ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

@MainActor
struct HartBeatWebsitePaths: View {
    @Environment(\.colorScheme) private var scheme
    let compact: Bool

    private func destination(_ title: String, audience: String, url: URL, primary: Bool) -> some View {
        Link(destination: url) {
            VStack(spacing: 3) {
                HStack(spacing: 4) {
                    Text(title).font(.headline)
                    Image(systemName: "arrow.up.right").font(.caption.bold()).accessibilityHidden(true)
                }
                Text(audience).font(.caption)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(primary ? Color(red: 0.16, green: 0.11, blue: 0.04) : HarvesterBrand.accent(scheme))
            .frame(maxWidth: .infinity, minHeight: 49)
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 8).fill(primary ? HarvesterBrand.gold : Color.secondary.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(HarvesterBrand.gold.opacity(0.85), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(InvitationHotSurface())
        .help(url.absoluteString)
        .accessibilityLabel(title + ", " + audience)
    }

    var body: some View {
        HStack(spacing: 10) {
            destination(compact ? "Visit HartBeatOS.com" : "Explore HartBeat OS", audience: "For businesses", url: HarvesterBrand.homepage, primary: false)
            destination("Explore CrowdBuild", audience: "For developers", url: HarvesterBrand.crowdBuild, primary: true)
        }
    }
}

@MainActor
struct KnowledgeInvitationView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HartBeatLogo().frame(width: 180, height: 56)
                Spacer()
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(HarvesterBrand.invitationTitle).font(.system(size: 26, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                    if let url = Bundle.main.url(forResource: "HartBeatOS-CrowdBuild-Invitation", withExtension: "jpg"),
                       let image = NSImage(contentsOf: url) {
                        Image(nsImage: image).resizable().scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .accessibilityLabel("An illustration of the HartBeat OS CrowdBuild vision, with Architects gathered in a future city.")
                    }
                    HarvesterBrandStatement(compact: false)
                    Text("Discover HartBeat OS — the Swiss Army Knife for Business AI.").font(.headline)
                    HartBeatMissionExample(compact: false)
                    Text(HarvesterBrand.freeAppMessage).fixedSize(horizontal: false, vertical: true)
                    Text("Let’s build a better future together.").font(.headline).foregroundStyle(HarvesterBrand.accent(scheme))
                    Divider()
                    HartBeatArchitectAttribution(compact: false)
                    HartBeatWebsitePaths(compact: false)
                    Text(HarvesterBrand.philosophy).font(.caption.bold()).foregroundStyle(HarvesterBrand.accent(scheme))
                        .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                }
                .padding(.trailing, 3)
            }
            .frame(height: min(850, max(220, (NSScreen.main?.visibleFrame.height ?? 740) - 145)))
        }
        .padding(20)
        .frame(width: min(760, max(480, (NSScreen.main?.visibleFrame.width ?? 960) - 60)))
    }
}
