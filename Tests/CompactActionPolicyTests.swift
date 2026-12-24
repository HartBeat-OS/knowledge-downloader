import Foundation

@main
struct CompactActionPolicyTests {
    static func main() {
        let suite = "com.hartbeatos.tests." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { fatalError("Cannot create test preferences") }
        defer { defaults.removePersistentDomain(forName: suite) }
        precondition(KnowledgeAction.restored(from: defaults) == .download)
        precondition(KnowledgeAction.allCases == [.download, .video, .local, .audio, .screenshot, .localVisual])
        precondition(!KnowledgeAction.automaticVisualEnabled(in: defaults))
        defaults.set(true, forKey: KnowledgeAction.automaticVisualKey)
        precondition(KnowledgeAction.automaticVisualEnabled(in: defaults))
        for action in KnowledgeAction.allCases {
            precondition(action.showsDirectDownloadSetup == (action == .download))
            precondition(action.showsInlineAutomaticVisualOption == (action == .video))
            precondition(action.selectedActionCaption == (action == .download ? "Paste the video URL in Step 2, then click on the button below." : "2 > Click/tap on the button below"))
            precondition((action.showsDirectDownloadSetup || action.showsInlineAutomaticVisualOption) == action.supportsAutomaticVisualExtraction)
            precondition(action.showsVisualExtraction == [.download, .video, .localVisual].contains(action))
            precondition(action.supportsAutomaticVisualExtraction == [.download, .video].contains(action))
            action.remember(in: defaults)
            precondition(KnowledgeAction.restored(from: defaults) == action)
        }
        defaults.set("whisper", forKey: KnowledgeAction.preferenceKey)
        precondition(KnowledgeAction.restored(from: defaults) == .download)
        defaults.set("invalid", forKey: KnowledgeAction.preferenceKey)
        precondition(KnowledgeAction.restored(from: defaults) == .download)
        print("Compact action preference tests passed (default, all six selections, conditional visibility and default-off automatic preference, legacy Whisper and invalid preference fallback).")
    }
}
