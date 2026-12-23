import Foundation

@main
struct ShareInvitationPolicyTests {
    static func main() {
        let url = "https://github.com/HartBeat-OS/knowledge-harvester"
        precondition(ShareInvitationPolicy.repository.absoluteString == url)
        let original = ShareInvitationPolicy.defaultMessage
        precondition(original.hasPrefix("Hi there!\n\n"))
        precondition(original.contains("private offline knowledge library"))
        precondition(original.hasSuffix("Download your FREE copy today:\n" + url))
        precondition(original.components(separatedBy: url).count == 2)
        precondition(original.contains("Feed Your AI with Harvested Knowledge."))
        precondition(ShareInvitationPolicy.clipboardMessage(original) == original)
        precondition(ShareInvitationPolicy.clipboardMessage("  Try this!\n\n") == "  Try this!\n\n")
        precondition(ShareInvitationPolicy.clipboardMessage(" \t\n") == nil)
        precondition(ShareInvitationPolicy.clipboardMessage("¡Hola! ❤️") == "¡Hola! ❤️")
        print("Share invitation policy tests passed (greeting, inline public URL once, exact editor copy, blank and Unicode text).")
    }
}
