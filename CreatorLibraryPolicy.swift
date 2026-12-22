import Foundation

enum CreatorOrder: String, CaseIterable, Identifiable, Sendable {
    case newest = "Latest to oldest", oldest = "Oldest to latest"
    var id: String { rawValue }
}
enum CreatorScope: String, CaseIterable, Identifiable, Sendable {
    case ten = "Latest 10", fifty = "Latest 50", hundred = "Latest 100", all = "All available (RC limit 100)", new = "Only new (RC limit 100)"
    var id: String { rawValue }
    var limit: Int { switch self { case .ten: return 10; case .fifty: return 50; default: return 100 } }
}
enum CreatorOutput: String, CaseIterable, Identifiable, Codable, Sendable {
    case transcript = "Transcript Only", audio = "Audio + Transcript", video = "Video + Audio + Transcript"
    var id: String { rawValue }
    var folder: String { switch self { case .transcript: return "transcript"; case .audio: return "audio"; case .video: return "video" } }
}
struct CreatorItem: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let source: String
    let date: String?
    let duration: Double?
    let position: Int
    let local: Bool
}
enum CreatorPolicy {
    static let cap = 100
    static let modeKey = "hartbeatKnowledgeBatchMode"
    static func youtubeURL(_ input: String) -> URL? {
        guard let c = URLComponents(string: input.trimmingCharacters(in: .whitespacesAndNewlines)),
              c.scheme?.lowercased() == "https", ["youtube.com", "www.youtube.com", "m.youtube.com"].contains(c.host?.lowercased() ?? ""),
              c.user == nil, c.password == nil, c.port == nil else { return nil }
        let parts = c.path.split(separator: "/").map(String.init)
        var out = URLComponents()
        out.scheme = "https"
        out.host = "www.youtube.com"
        if parts == ["playlist"], let list = c.queryItems?.first(where: { $0.name == "list" })?.value,
           list.range(of: #"^[A-Za-z0-9_-]{10,100}$"#, options: .regularExpression) != nil {
            out.path = "/playlist"; out.queryItems = [URLQueryItem(name: "list", value: list)]
        } else if let first = parts.first, first.hasPrefix("@"), (parts.count == 1 || parts.count == 2 && parts[1] == "videos"),
                  first.count > 1, first.count <= 100, !first.contains("\\") {
            out.path = "/" + first + "/videos"
        } else if parts.count == 2 || parts.count == 3 && parts[2] == "videos" {
            guard parts[0] == "channel", parts[1].range(of: #"^UC[A-Za-z0-9_-]{22}$"#, options: .regularExpression) != nil else { return nil }
            out.path = "/channel/" + parts[1] + "/videos"
        } else { return nil }
        return out.url
    }
    static func validVideoID(_ id: String) -> Bool {
        id.range(of: #"^[A-Za-z0-9_-]{11}$"#, options: .regularExpression) != nil
    }
    static func date(_ raw: String?) -> String? {
        guard let raw, raw.range(of: #"^[0-9]{8}$"#, options: .regularExpression) != nil else { return nil }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyyMMdd"; f.isLenient = false
        guard let d = f.date(from: raw), f.string(from: d) == raw else { return nil }
        return String(raw.prefix(4)) + "-" + String(raw.dropFirst(4).prefix(2)) + "-" + String(raw.suffix(2))
    }
    static func sorted(_ items: [CreatorItem], order: CreatorOrder) -> [CreatorItem] {
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }.sorted { a, b in
            switch (a.date, b.date) {
            case let (x?, y?) where x != y: return order == .newest ? x > y : x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return a.position == b.position ? a.id < b.id : a.position < b.position
            }
        }
    }
    static func safeText(_ value: String) -> String {
        value.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
    }
}
