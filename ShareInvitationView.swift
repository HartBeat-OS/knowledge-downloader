import AppKit
import SwiftUI

@MainActor
private final class ShareInvitationState: ObservableObject {
    @Published var message = ShareInvitationPolicy.defaultMessage
    @Published var status = ""

    // No reads or writes to the clipboard on open, edit, or close.
    func copy(_ value: String, confirmation: String) {
        let clipboard = NSPasteboard.general
        clipboard.clearContents()
        status = clipboard.setString(value, forType: .string)
            ? confirmation : "Unable to copy. Please try again."
    }
}

@MainActor
struct ShareInvitationView: View {
    let onClose: () -> Void
    @StateObject private var state = ShareInvitationState()
    @Environment(\.colorScheme) private var scheme

    private var invitation: String { ShareInvitationPolicy.invitation(state.message) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "square.and.arrow.up")
                    .font(.title2)
                    .foregroundStyle(HarvesterBrand.accent(scheme))
                    .accessibilityHidden(true)
                Text("Share Knowledge Harvester").font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Close") { onClose() }
                    .keyboardShortcut(.cancelAction).fixedSize()
            }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Share this app with anyone! Click Copy Invitation & Link, then paste it into a text message, messaging app, or email and send it to anyone you think would appreciate or need it.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Public GitHub link").font(.headline)
                    HStack(alignment: .center, spacing: 8) {
                        Text(ShareInvitationPolicy.repository.absoluteString)
                            .font(.callout).textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button {
                            state.copy(ShareInvitationPolicy.repository.absoluteString, confirmation: "Link copied.")
                        } label: {
                            Label("Copy Link", systemImage: "doc.on.doc")
                        }
                        .help("Copy only the public GitHub link")
                        .fixedSize()
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.10)))
                    Text("Personal invitation").font(.headline)
                    Text("Make it your own. The public GitHub link is appended automatically.")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    TextEditor(text: Binding(get: { state.message }, set: { value in
                        state.message = value
                        state.status = ""
                    }))
                        .font(.body)
                        .frame(minHeight: 240)
                        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.secondary.opacity(0.35), lineWidth: 1).allowsHitTesting(false))
                        .accessibilityLabel("Edit personal invitation")
                    Button {
                        state.copy(invitation, confirmation: "Invitation and link copied.")
                    } label: {
                        Label("Copy Invitation & Link", systemImage: "doc.on.doc")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    // macOS chooses the available sharing services. Only this
                    // explicit gesture hands the edited invitation to the OS.
                    ShareLink(item: invitation) {
                        Label("Share…", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .help("Open the native macOS sharing menu")
                    if !state.status.isEmpty {
                        Text(state.status).font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel(state.status)
                    }
                    Link(destination: ShareInvitationPolicy.repository) {
                        Label("Visit GitHub Repository", systemImage: "arrow.up.right")
                    }
                    Divider()
                    Text(HarvesterBrand.collaboration)
                        .font(.caption.bold())
                        .foregroundStyle(HarvesterBrand.accent(scheme))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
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
