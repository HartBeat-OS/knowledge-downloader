import Foundation

enum KnowledgeAction: String, CaseIterable, Identifiable {
    case download, video, local, audio, screenshot, whisper
    var id: String { rawValue }
    static let preferenceKey = "hartbeatKnowledgeSelectedAction"
    static func restored(from defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: preferenceKey).flatMap { Self(rawValue: $0) } ?? .download
    }
    func remember(in defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.preferenceKey)
    }
}
