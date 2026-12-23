import Foundation

/// Only a fixed public project URL and the user's invitation text are shared.
enum ShareInvitationPolicy {
    static let repository = URL(string: "https://github.com/HartBeat-OS/knowledge-harvester")!

    static let defaultMessage = """
    I've been using HartBeat OS Knowledge Harvester, and I think you should too!

    It's an incredibly useful FREE app that lets you harvest knowledge, build your own private offline knowledge library, and feed your AI to create better anything.

    Capture videos, record your screen, remove image backgrounds, transcribe audio, podcasts and radio talk shows, and so much more.

    Go Beyond Prompting. Feed Your AI with Harvested Knowledge. Create Better Anything.

    Download your FREE copy today:
    """

    static func invitation(_ message: String) -> String {
        let body = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return body.isEmpty ? repository.absoluteString : body + "\n\n" + repository.absoluteString
    }
}
