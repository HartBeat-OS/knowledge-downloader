import Foundation

/// The displayed invitation is the complete clipboard payload.
enum ShareInvitationPolicy {
    static let repository = URL(string: "https://github.com/HartBeat-OS/knowledge-harvester")!

    static let defaultMessage = """
    Hi there!

    I've been using HartBeat OS Knowledge Harvester, and I think you should too!

    It's an incredibly useful FREE app that lets you harvest knowledge, build your own private offline knowledge library, and feed your AI to create better anything.

    Capture videos, record your screen, remove image backgrounds, transcribe audio, podcasts and radio talk shows, and so much more.

    Go Beyond Prompting. Feed Your AI with Harvested Knowledge. Create Better Anything.

    Download your FREE copy today!
    Available for Apple Silicon Macs (M1 and newer). Not currently available for Windows or mobile devices.

    \(repository.absoluteString)
    """

    /// Reject a blank message, but otherwise preserve the exact editor contents.
    static func clipboardMessage(_ message: String) -> String? {
        message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : message
    }
}
