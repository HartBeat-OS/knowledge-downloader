import SwiftUI
import AppKit
import ImageIO

// The invitation is bundled artwork and native text; no remote content is
// loaded. These destinations were checked against the live public website.
enum HarvesterBrand {
    static let homepage = URL(string: "https://hartbeatos.com/")!
    static let about = URL(string: "https://hartbeatos.com/about/")!
    static let crowdBuild = URL(string: "https://hartbeatos.com/crowdbuild/")!
    // Temporary public homepage; replace only after the founder verifies our listing.
    static let reviewDestination = URL(string: "https://www.trustpilot.com/")!
    static let githubRepository = URL(string: "https://github.com/HartBeat-OS/knowledge-harvester")!
    static let githubIssues = URL(string: "https://github.com/HartBeat-OS/knowledge-harvester/issues")!
    static let invitationTitle = "Your Invitation to Build a Better AI Future"
    static let beyondPrompting = "Go Beyond Prompting."
    static let feed = "Feed Your AI with Harvested Knowledge."
    static let create = "Create Better Anything."
    static let principle = "Good Input = Good Output."
    static let philosophy = "Harvest. Extract. Organize Knowledge. Empower Your AI."
    static let description = "An indispensable tool to harvest, extract, and organize knowledge — empowering you and your AI to create better anything."
    static let mission = "“Hey Genie, I need 50 new qualified leads for my sales team by tomorrow.”"
    static let attribution = "Architected by Richard Hart"
    static let architect = "Architect 0000 · HartBeat OS, Inc."
    static let collaboration = "Envisioned by One. Built by Many. Used by All."
    static let developerInvitation = "Developers worldwide are invited to explore our CrowdBuild initiative and help shape the future of AI."
    static let harvesterOrigin = "We originally created HartBeat OS Knowledge Harvester for ourselves while developing the HartBeat OS Business AI Appliance."
    static let harvesterNeed = "We needed a powerful tool to feed our development AI with the latest knowledge from videos, transcripts, images, audio and research materials."
    static let harvesterRealization = "When we realized how indispensable this app had become in helping us build a Business AI Operating System, we asked ourselves:"
    static let harvesterQuestion = "If it empowered us to build HartBeat OS, imagine what it could empower you to create."
    static let harvesterAudience = "Whether you're a content creator, researcher, writer, website designer, software developer, entrepreneur or business professional, better knowledge can empower you and your AI to create better anything."
    static let harvesterGift = "That's why we decided to make this app available to everyone — absolutely FREE — as our contribution toward building a better world in the Age of AI."
    static let broaderVision = "If you love our Knowledge Harvester, we believe you'll love discovering the greater innovation that inspired its creation."

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.94, green: 0.78, blue: 0.48) : Color(red: 0.43, green: 0.28, blue: 0.08)
    }
    static let gold = Color(red: 0.91, green: 0.73, blue: 0.41)
    static let doersTagline = "Your Skilled AI Doers Army."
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

// Compact utility buttons change their own fill, never add a hover box or
// resize. Keep the native Button action, pressed state and accessibility.
@MainActor
struct UtilityHoverButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        UtilityHoverButtonFace(label: configuration.label, pressed: configuration.isPressed)
    }
}

@MainActor
private struct UtilityHoverButtonFace<Label: View>: View {
    let label: Label
    let pressed: Bool
    @Environment(\.isEnabled) private var enabled
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var hover = BrandHover()

    private var hot: Bool { enabled && hover.active }

    private var fill: Color {
        if hot {
            return HarvesterBrand.gold.opacity(pressed ? 0.84 : 1)
        }
        return Color.primary.opacity(enabled ? (pressed ? 0.20 : (scheme == .dark ? 0.12 : 0.08)) : 0.045)
    }

    var body: some View {
        label
            .foregroundStyle(hot ? Color.black : Color.primary.opacity(enabled ? 1 : 0.42))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .frame(minHeight: 25)
            .fixedSize(horizontal: true, vertical: false)
            .background(RoundedRectangle(cornerRadius: 6).fill(fill))
            .contentShape(RoundedRectangle(cornerRadius: 6))
            .onHover { inside in hover.active = inside }
            .onDisappear { hover.active = false }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.10), value: hot)
    }
}

// The platform menu uses the same neutral/gold face as Settings. A native
// Menu contains the existing selection-bound Picker; hover never opens it.
@MainActor
struct UtilityHoverMenuLabel: View {
    let title: String

    var body: some View {
        UtilityHoverButtonFace(label: HStack(spacing: 6) {
            Text(title).lineLimit(1)
            Spacer(minLength: 4)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 10, weight: .semibold))
                .accessibilityHidden(true)
        }.frame(width: 126), pressed: false)
    }
}

// Shared pointer state for the existing colored button faces. The closure
// changes their own fill only; the full-size native Button still owns taps.
@MainActor
struct ColoredButtonHoverSurface<Content: View>: View {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var hover = BrandHover()
    let content: (Bool) -> Content

    private var hot: Bool { enabled && hover.active }

    var body: some View {
        content(hot)
            .onHover { inside in hover.active = inside }
            .onDisappear { hover.active = false }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.10), value: hot)
    }
}

// Feedback invitation, not an aggregate rating. The button opens a local
// chooser only, and native Links open the user's browser on explicit selection.
@MainActor
struct FeedbackInvitationButton: View {
    let onOpen: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: onOpen) {
            VStack(spacing: 3) {
                HStack(spacing: 4) {
                    ForEach(0..<5, id: \.self) { _ in
                        Image(systemName: "star")
                            .font(.system(size: 13, weight: .semibold))
                    }
                }
                .foregroundStyle(HarvesterBrand.accent(scheme))
                .accessibilityHidden(true)
                Text("How useful is this app?")
                    .font(.caption.bold())
                HStack(spacing: 3) {
                    Text("Share Feedback").font(.caption2)
                    Image(systemName: "chevron.right").font(.caption2)
                        .accessibilityHidden(true)
                }
                .foregroundStyle(HarvesterBrand.accent(scheme))
            }
            .multilineTextAlignment(.center)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(InvitationHotSurface())
        .help("Choose Trustpilot or GitHub to share feedback. No rating is displayed.")
        .accessibilityLabel("Share Feedback")
        .accessibilityHint("Opens the feedback options. No rating is displayed or submitted.")
    }
}

@MainActor
struct FeedbackChooserView: View {
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme

    private func option(_ title: String, detail: String, icon: String, destination: URL) -> some View {
        Link(destination: destination) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(HarvesterBrand.accent(scheme))
                    .frame(width: 30)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(detail).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.right")
                    .font(.caption.bold()).foregroundStyle(HarvesterBrand.accent(scheme))
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color.secondary.opacity(0.08)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1).allowsHitTesting(false))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(InvitationHotSurface())
        .accessibilityLabel(title)
        .accessibilityHint(detail + " Opens in your browser.")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Your Feedback Matters").font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { onClose() }.keyboardShortcut(.cancelAction)
                    .fixedSize()
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Help us make HartBeat OS Knowledge Harvester better. Choose one or more ways to share your experience.")
                        .fixedSize(horizontal: false, vertical: true)
                    option("Review on Trustpilot",
                           detail: "Share an honest review. Opens the homepage until our review profile is linked.",
                           icon: "text.bubble", destination: HarvesterBrand.reviewDestination)
                    option("Star on GitHub",
                           detail: "Open the project and click Star to show your support.",
                           icon: "star", destination: HarvesterBrand.githubRepository)
                    option("Report a Bug or Suggest a Feature",
                           detail: "Share technical feedback in GitHub Issues. Issues are public; omit private information.",
                           icon: "lightbulb", destination: HarvesterBrand.githubIssues)
                    Text("All feedback is optional. Links open in your browser; the app does not collect or submit feedback.")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4)
                .padding(.trailing, 28)
                .padding(.vertical, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// Every preview and its enlarged view use the same bundled original.
struct InvitationArtwork {
    let resource: String
    let fileExtension: String
    let title: String
    let illustration: String

    var url: URL? { Bundle.main.url(forResource: resource, withExtension: fileExtension) }

    static let crowdBuild = Self(resource: "HartBeatOS-CrowdBuild-Invitation", fileExtension: "jpg",
        title: "HartBeat OS CrowdBuild", illustration: "Architects gathered in a future city.")
    static let genie = Self(resource: "HartBeatOS-Genie", fileExtension: "webp",
        title: "AI Genie", illustration: "The envisioned AI Genie concierge reaching out to the user.")
    static let maestro = Self(resource: "HartBeatOS-Maestro", fileExtension: "webp",
        title: "AI Maestro", illustration: "The envisioned AI Maestro coordinating a team through a mission plan.")
    static let beats = Self(resource: "HartBeatOS-Beats-Army", fileExtension: "webp",
        title: "Skilled AI Beats", illustration: "The envisioned army of specialized AI Beats.")
    static let inAction = Self(resource: "HartBeatOS-In-Action", fileExtension: "webp",
        title: "HartBeat OS in Action", illustration: "Concept illustration of human teams and AI workers across business functions, from ideas to delivery and improvement.")
}

@MainActor
private struct InvitationArtworkButton: View {
    let artwork: InvitationArtwork
    var height: CGFloat? = nil
    let onOpen: (InvitationArtwork) -> Void

    var body: some View {
        if let url = artwork.url, let image = NSImage(contentsOf: url) {
            Button { onOpen(artwork) } label: {
                Image(nsImage: image).resizable().scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(5)
                            .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 5))
                            .padding(4)
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .modifier(InvitationHotSurface())
            .help("Click to view full-size " + artwork.title)
            .accessibilityLabel("View full-size " + artwork.title)
            .accessibilityHint(artwork.illustration)
        }
    }
}

@MainActor
private final class ArtworkZoom: ObservableObject {
    @Published var actualSize = false
}

@MainActor
private struct InvitationArtworkViewer: View {
    let artwork: InvitationArtwork
    let image: NSImage
    let pixelWidth: Int
    let pixelHeight: Int
    let onClose: () -> Void
    @StateObject private var zoom = ArtworkZoom()
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(artwork.title).font(.headline).lineLimit(2)
                    Text("\(pixelWidth) × \(pixelHeight) px").font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Picker("Image scale", selection: $zoom.actualSize) {
                    Text("Fit").tag(false)
                    Text("100%").tag(true)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 116)
                .help("Fit the whole image, or view one source pixel per display pixel")
                Button { onClose() } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 22))
                }
                .buttonStyle(.plain)
                .help("Close image (Esc)")
                .accessibilityLabel("Close image")
                .keyboardShortcut(.cancelAction)
            }
            .padding(12)
            Divider()
            GeometryReader { viewport in
                if zoom.actualSize {
                    // One original pixel per backing pixel, including Retina.
                    let width = CGFloat(pixelWidth) / max(1, displayScale)
                    let height = CGFloat(pixelHeight) / max(1, displayScale)
                    ScrollView([.horizontal, .vertical]) {
                        Image(nsImage: image).resizable().interpolation(.none)
                            .frame(width: width, height: height)
                            .padding(12)
                            .frame(minWidth: viewport.size.width, minHeight: viewport.size.height)
                            .accessibilityLabel(artwork.illustration)
                    }
                } else {
                    Image(nsImage: image).resizable().interpolation(.high).scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(12)
                        .accessibilityLabel(artwork.illustration)
                }
            }
            .background(Color.black.opacity(0.88))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// Shared fixed header: the motto remains visible while either panel scrolls.
@MainActor
struct HarvesterBrandHeader: View {
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 12) {
            HartBeatLogo().frame(width: 225, height: 70)
            Text(HarvesterBrand.collaboration)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(HarvesterBrand.accent(scheme))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
            Button("Close") { onClose() }
                .keyboardShortcut(.cancelAction)
                .fixedSize()
        }
        .frame(maxWidth: .infinity)
    }
}

@MainActor
struct HarvesterBrandStatement: View {
    @Environment(\.colorScheme) private var scheme
    let compact: Bool

    var body: some View {
        VStack(alignment: compact ? .center : .leading, spacing: 4) {
            Text(HarvesterBrand.beyondPrompting).font(.system(size: compact ? 22 : 26, weight: .bold))
                .foregroundStyle(HarvesterBrand.accent(scheme))
            Text(HarvesterBrand.feed).font(.system(size: compact ? 24 : 28, weight: .bold))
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
    var stacked = false
    var onOpenArtwork: (InvitationArtwork) -> Void = { _ in }

    private var accent: Color { HarvesterBrand.accent(scheme) }

    private func role(_ title: String, _ subtitle: String, _ detail: String,
                      artwork: InvitationArtwork) -> some View {
        VStack(spacing: 6) {
            InvitationArtworkButton(artwork: artwork, height: stacked ? 145 : 126, onOpen: onOpenArtwork)
            Text(title).font(.headline).foregroundStyle(accent)
            Text(subtitle).font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Text(detail).font(.callout).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: stacked ? 198 : 220)
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.secondary.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.secondary.opacity(0.28), lineWidth: 1))
        .accessibilityElement(children: .contain)
    }

    private var genieCard: some View {
        role("AI Genie", "Your AI Concierge", "“Your wish is my command.”",
             artwork: .genie)
    }

    private var maestroCard: some View {
        role("AI Maestro", "Your AI Orchestrator", "Plans and coordinates your business mission.",
             artwork: .maestro)
    }

    private var beatsCard: some View {
        role("Skilled AI Beats", HarvesterBrand.doersTagline, "Apply specialized Skills to bring it to life.",
             artwork: .beats)
    }

    @ViewBuilder
    private var inAction: some View {
        if InvitationArtwork.inAction.url != nil {
            VStack(alignment: .leading, spacing: 6) {
                Text("HartBeat OS in Action").font(.headline).foregroundStyle(accent)
                InvitationArtworkButton(artwork: .inAction, onOpen: onOpenArtwork)
                Text("The vision: coordinated AI execution across your business.").font(.caption)
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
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
                Text("Here is a glimpse of the AI-powered workforce we are building for your business.").foregroundStyle(.secondary)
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
                compactRole("Skilled AI Beats", HarvesterBrand.doersTagline + " Bring it to life.")
            } else if stacked {
                VStack(spacing: 6) {
                    genieCard
                    Image(systemName: "arrow.down").foregroundStyle(accent).accessibilityHidden(true)
                    maestroCard
                    Image(systemName: "arrow.down").foregroundStyle(accent).accessibilityHidden(true)
                    beatsCard
                }
            } else {
                HStack(alignment: .center, spacing: 6) {
                    genieCard
                    Image(systemName: "arrow.right").foregroundStyle(accent).accessibilityHidden(true)
                    maestroCard
                    Image(systemName: "arrow.right").foregroundStyle(accent).accessibilityHidden(true)
                    beatsCard
                }
            }
            VStack(spacing: 4) {
                Text("Mission: Possible.").font(.title2.bold()).foregroundStyle(accent)
                if !compact { Text("Your wish. Our AI workforce. Coordinated execution.").font(.caption).foregroundStyle(.secondary) }
            }
            .frame(maxWidth: .infinity)
            if !compact { inAction }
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
        Link(destination: HarvesterBrand.about) {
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
        .help("About Richard Hart and HartBeat OS")
        .accessibilityLabel(HarvesterBrand.attribution + ", " + HarvesterBrand.architect)
    }

    var body: some View {
        VStack(alignment: compact ? .center : .leading, spacing: 9) {
            if compact {
                attributionLink
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(HarvesterBrand.gold.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(HarvesterBrand.gold.opacity(0.40), lineWidth: 1))
            } else {
                attributionLink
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
    var stacked = false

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
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            destination(compact ? "Visit HartBeatOS.com" : "Explore HartBeat OS", audience: "For businesses", url: HarvesterBrand.homepage, primary: false)
            destination("Explore CrowdBuild", audience: "For developers", url: HarvesterBrand.crowdBuild, primary: true)
        }
    }
}

// An ordinary, independent macOS window. It is neither a modal sheet nor a
// floating panel. The hosting controller must not infer fixed window sizing
// from the SwiftUI scroll content; AppKit owns the window sizing policy.
@MainActor
final class InvitationWindowPresenter: NSObject, ObservableObject, NSWindowDelegate {
    private var window: NSWindow?
    private var artworkWindow: NSWindow?

    func show() {
        if let existing = window, existing.isVisible || existing.isMiniaturized {
            if existing.isMiniaturized { existing.deminiaturize(nil) }
            existing.makeKeyAndOrderFront(nil)
            if let viewer = artworkWindow { viewer.makeKeyAndOrderFront(nil) }
            return
        }

        let available = (NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 960, height: 740)
        let width = min(760, max(340, available.width - 48))
        let height = min(680, max(240, available.height - 85))
        let invitation = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        invitation.title = HarvesterBrand.invitationTitle
        invitation.isReleasedWhenClosed = false
        invitation.isMovable = true
        invitation.tabbingMode = .disallowed
        invitation.delegate = self
        let hosting = NSHostingController(rootView: KnowledgeInvitationView(
            onClose: { [weak self] in self?.close() },
            onOpenArtwork: { [weak self] artwork in self?.showArtwork(artwork) }
        ))
        hosting.sizingOptions = []
        invitation.contentViewController = hosting
        invitation.contentMinSize = NSSize(width: min(460, width), height: min(320, height))
        invitation.setContentSize(NSSize(width: width, height: height))
        let frame = invitation.frame
        invitation.setFrameOrigin(NSPoint(
            x: available.midX - frame.width / 2,
            y: available.midY - frame.height / 2
        ))
        window = invitation
        invitation.makeKeyAndOrderFront(nil)
    }

    private func showArtwork(_ artwork: InvitationArtwork) {
        guard let invitation = window, invitation.isVisible,
              let url = artwork.url,
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let decoded = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return }
        let image = NSImage(cgImage: decoded, size: NSSize(width: CGFloat(decoded.width), height: CGFloat(decoded.height)))
        // Only one image viewer can exist; replacement must not close the invitation.
        closeArtwork(restoreFocus: false)
        let available = (invitation.screen ?? NSScreen.main)?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 960, height: 740)
        let width = min(available.width - 48, max(480, CGFloat(decoded.width) + 24))
        let height = min(available.height - 85, max(340, CGFloat(decoded.height) + 100))
        let viewer = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        viewer.title = artwork.title
        viewer.isReleasedWhenClosed = false
        viewer.isMovable = true
        viewer.tabbingMode = .disallowed
        viewer.delegate = self
        let hosting = NSHostingController(rootView: InvitationArtworkViewer(
            artwork: artwork, image: image, pixelWidth: decoded.width, pixelHeight: decoded.height,
            onClose: { [weak self] in self?.closeArtwork() }
        ))
        hosting.sizingOptions = []
        viewer.contentViewController = hosting
        viewer.contentMinSize = NSSize(width: min(360, width), height: min(240, height))
        viewer.setContentSize(NSSize(width: width, height: height))
        viewer.setFrameOrigin(NSPoint(x: available.midX - viewer.frame.width / 2,
                                      y: available.midY - viewer.frame.height / 2))
        artworkWindow = viewer
        viewer.makeKeyAndOrderFront(nil)
    }

    private func closeArtwork(restoreFocus: Bool = true) {
        guard let current = artworkWindow else { return }
        artworkWindow = nil
        current.close()
        if restoreFocus { focusInvitation() }
    }

    private func focusInvitation() {
        if let invitation = window, invitation.isVisible, !invitation.isMiniaturized {
            invitation.makeKeyAndOrderFront(nil)
        }
    }

    func close() {
        let current = window
        window = nil
        closeArtwork(restoreFocus: false)
        current?.close()
    }

    // Native red close buttons must follow the same lifetime policy as the X.
    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow else { return }
        if closing === artworkWindow {
            artworkWindow = nil
            focusInvitation()
        } else if closing === window {
            window = nil
            closeArtwork(restoreFocus: false)
        }
    }
}

@MainActor
struct KnowledgeInvitationView: View {
    let onClose: () -> Void
    let onOpenArtwork: (InvitationArtwork) -> Void
    @Environment(\.colorScheme) private var scheme

    // The free standalone app and the separate Business AI Appliance vision
    // are intentionally presented as two distinct sections.
    private var knowledgeHarvesterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HartBeat OS Knowledge Harvester").font(.title2.bold())
            Text("Our FREE contribution to the world")
                .font(.headline).foregroundStyle(HarvesterBrand.accent(scheme))
            HarvesterBrandStatement(compact: false)
            Text(HarvesterBrand.harvesterOrigin)
            Text(HarvesterBrand.harvesterNeed)
            Text(HarvesterBrand.harvesterRealization)
            Text(HarvesterBrand.harvesterQuestion)
                .font(.headline).foregroundStyle(HarvesterBrand.accent(scheme))
            Text(HarvesterBrand.harvesterAudience)
            Text(HarvesterBrand.harvesterGift)
            Divider()
            Text(HarvesterBrand.philosophy).font(.callout.bold())
                .foregroundStyle(HarvesterBrand.accent(scheme))
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(HarvesterBrand.gold.opacity(0.45), lineWidth: 1))
    }

    private func widerVisionSection(stacked: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("From Our FREE App to Our Bigger Vision").font(.title3.bold())
                .foregroundStyle(HarvesterBrand.accent(scheme))
                .fixedSize(horizontal: false, vertical: true)
            Text(HarvesterBrand.broaderVision).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                Text("Discover HartBeat OS").font(.system(size: 26, weight: .bold))
                Text("The Swiss Army Knife for Business AI.").font(.title2.bold())
                    .foregroundStyle(HarvesterBrand.accent(scheme))
                Text("HartBeat OS Business AI Appliance").font(.callout).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            InvitationArtworkButton(artwork: .crowdBuild, onOpen: onOpenArtwork)
            HartBeatMissionExample(compact: false, stacked: stacked, onOpenArtwork: onOpenArtwork)
            Text("Let’s build a better future together.").font(.headline).foregroundStyle(HarvesterBrand.accent(scheme))
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            HartBeatArchitectAttribution(compact: false)
            HartBeatWebsitePaths(compact: false, stacked: stacked)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HarvesterBrandHeader(onClose: onClose)
            Divider()
            GeometryReader { viewport in
                let stacked = viewport.size.width < 590
                ScrollViewReader { position in
                    ScrollView(.vertical) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(HarvesterBrand.invitationTitle).font(.system(size: 26, weight: .bold))
                                .fixedSize(horizontal: false, vertical: true)
                                .id("invitation-top")
                            knowledgeHarvesterSection
                            Rectangle().fill(HarvesterBrand.gold.opacity(0.7)).frame(height: 2)
                                .padding(.vertical, 8).accessibilityHidden(true)
                            widerVisionSection(stacked: stacked)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        // Reserve an internal gutter even for overlay scrollers.
                        // This also applies when macOS always displays scroll bars.
                        .padding(.leading, 4)
                        .padding(.trailing, 28)
                        .padding(.vertical, 4)
                    }
                    .onAppear {
                        position.scrollTo("invitation-top", anchor: .top)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
