import Foundation

@main
struct ShareInvitationPolicyTests {
    static func main() {
        let url = "https://github.com/HartBeat-OS/knowledge-harvester"
        precondition(ShareInvitationPolicy.repository.absoluteString == url)
        let original = ShareInvitationPolicy.defaultMessage
        precondition(original.contains("private offline knowledge library"))
        precondition(original.contains("Download your FREE copy today:"))
        precondition(original.contains("Feed Your AI with Harvested Knowledge."))
        precondition(ShareInvitationPolicy.invitation(original) == original + "\n\n" + url)
        precondition(ShareInvitationPolicy.invitation("  Try this!\n\n") == "Try this!\n\n" + url)
        precondition(ShareInvitationPolicy.invitation(" \t\n") == url)
        precondition(ShareInvitationPolicy.invitation("¡Hola! ❤️") == "¡Hola! ❤️\n\n" + url)
        print("Share invitation policy tests passed (public URL, approved copy, edited/empty and Unicode text).")
    }
}
