import AppKit
import SwiftUI

@MainActor
private final class ShareInvitationState: ObservableObject {
    @Published var message = ShareInvitationPolicy.defaultMessage
    @Published var status = ""

    // Only an explicit Copy Message gesture replaces the clipboard.
    func copyMessage() {
        guard let value = ShareInvitationPolicy.clipboardMessage(message) else { return }
        let clipboard = NSPasteboard.general
        clipboard.clearContents()
        status = clipboard.setString(value, forType: .string)
            ? "Message copied to clipboard." : "Unable to copy. Please try again."
    }
}

@MainActor
struct ShareInvitationView: View {
    let onClose: () -> Void
    @StateObject private var state = ShareInvitationState()
    @Environment(\.colorScheme) private var scheme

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
            Text("Share this app with anyone! Click Copy Message, then paste it into a text message, messaging app, or email and send it to anyone you think would appreciate or need it.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Personal invitation").font(.headline)
            // TextEditor is itself scrollable. Keep the footer outside it so
            // resizing or scrolling a long message cannot hide Copy Message.
            TextEditor(text: Binding(get: { state.message }, set: { value in
                state.message = value
                state.status = ""
            }))
                .font(.body)
                .frame(minHeight: 60, maxHeight: .infinity)
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.secondary.opacity(0.35), lineWidth: 1).allowsHitTesting(false))
                .accessibilityLabel("Edit complete personal invitation, including download link")
                .layoutPriority(1)
            Button {
                state.copyMessage()
            } label: {
                Label("Copy Message", systemImage: "doc.on.doc")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(ShareInvitationPolicy.clipboardMessage(state.message) == nil)
            .help("Copy the entire displayed message, including the link")
            if !state.status.isEmpty {
                Text(state.status).font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(state.status)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
