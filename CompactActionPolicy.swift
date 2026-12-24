import Foundation

enum KnowledgeAction: String, CaseIterable, Identifiable {
    case download, video, local, audio, screenshot, localVisual
    var showsDirectDownloadSetup: Bool { self == .download }
    var showsInlineAutomaticVisualOption: Bool { self == .video }
    var selectedActionCaption: String { showsDirectDownloadSetup ? "Paste the video URL in Step 2, then click on the button below." : "2 > Click/tap on the button below" }
    var showsVisualExtraction: Bool { self == .download || self == .video || self == .localVisual }
    var supportsAutomaticVisualExtraction: Bool { self == .download || self == .video }
    static let automaticVisualKey = "ivkeAutomaticAfterVideo"
    static func automaticVisualEnabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: automaticVisualKey)
    }
    var id: String { rawValue }
    static let preferenceKey = "hartbeatKnowledgeSelectedAction"
    static func restored(from defaults: UserDefaults = .standard) -> Self {
        // Old "whisper" selections are no longer actions; default to download without executing.
        defaults.string(forKey: preferenceKey).flatMap { Self(rawValue: $0) } ?? .download
    }
    func remember(in defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.preferenceKey)
    }
}
