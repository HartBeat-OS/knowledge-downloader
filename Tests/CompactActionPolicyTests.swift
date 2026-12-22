import Foundation

@main
struct CompactActionPolicyTests {
    static func main() {
        let suite = "com.hartbeatos.tests." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { fatalError("Cannot create test preferences") }
        defer { defaults.removePersistentDomain(forName: suite) }
        precondition(KnowledgeAction.restored(from: defaults) == .download)
        precondition(KnowledgeAction.allCases == [.download, .video, .local, .audio, .screenshot])
        for action in KnowledgeAction.allCases {
            action.remember(in: defaults)
            precondition(KnowledgeAction.restored(from: defaults) == action)
        }
        defaults.set("whisper", forKey: KnowledgeAction.preferenceKey)
        precondition(KnowledgeAction.restored(from: defaults) == .download)
        defaults.set("invalid", forKey: KnowledgeAction.preferenceKey)
        precondition(KnowledgeAction.restored(from: defaults) == .download)
        print("Compact action preference tests passed (default, all five selections, legacy Whisper and invalid preference fallback).")
    }
}
