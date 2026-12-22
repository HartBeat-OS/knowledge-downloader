import Foundation

enum CreatorPlatform: String, CaseIterable, Identifiable, Sendable {
    case youtube = "YouTube", tiktok = "TikTok", facebook = "Facebook", instagram = "Instagram", x = "X", linkedin = "LinkedIn", reddit = "Reddit", substack = "Substack", local = "Local files — transcribe only"
    var id: String { rawValue }
    var supported: Bool { self == .youtube || self == .tiktok || self == .local }
    var menuLabel: String { rawValue + (supported ? "" : " (not available)") }
    var placeholder: String {
        switch self {
        case .youtube: return "https://www.youtube.com/@creator"
        case .tiktok: return "https://www.tiktok.com/@creator"
        default: return "Creator profile URL"
        }
    }
}

enum CreatorOrder: String, CaseIterable, Identifiable, Sendable {
    case newest = "Latest to oldest", oldest = "Oldest to latest"
    var id: String { rawValue }
}
enum CreatorScope: String, CaseIterable, Identifiable, Sendable {
    case ten = "10 items", fifty = "50 items", hundred = "100 items", all = "All found (up to 100)", new = "Only new (up to 100)"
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
    var timestamp: Double? = nil
    var description: String? = nil
    var hashtags: [String]? = nil
}
enum CreatorPolicy {
    static let cap = 100
    static let modeKey = "hartbeatKnowledgeBatchMode"
    static func youtubeURL(_ input: String) -> URL? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let expanded = trimmed.hasPrefix("@") ? "https://www.youtube.com/" + trimmed : trimmed
        guard let c = URLComponents(string: expanded),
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
                  first.range(of: #"^@[A-Za-z0-9_.-]{1,100}$"#, options: .regularExpression) != nil {
            out.path = "/" + first + "/videos"
        } else if parts.count == 2 || parts.count == 3 && parts[2] == "videos" {
            guard parts[0] == "channel", parts[1].range(of: #"^UC[A-Za-z0-9_-]{22}$"#, options: .regularExpression) != nil else { return nil }
            out.path = "/channel/" + parts[1] + "/videos"
        } else { return nil }
        return out.url
    }
    static func tiktokURL(_ input: String) -> URL? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let expanded = trimmed.hasPrefix("@") ? "https://www.tiktok.com/" + trimmed : trimmed
        guard let c = URLComponents(string: expanded),
              c.scheme?.lowercased() == "https", ["tiktok.com", "www.tiktok.com"].contains(c.host?.lowercased() ?? ""),
              c.user == nil, c.password == nil, c.port == nil,
              c.path.range(of: #"^/@[A-Za-z0-9_.]{1,24}/?$"#, options: .regularExpression) != nil else { return nil }
        let handle = c.path.split(separator: "/")[0]
        return URL(string: "https://www.tiktok.com/" + String(handle))
    }
    static func remoteURL(_ input: String, platform: CreatorPlatform) -> URL? {
        switch platform {
        case .youtube: return youtubeURL(input)
        case .tiktok: return tiktokURL(input)
        default: return nil
        }
    }
    static func detectPlatform(_ input: String) -> CreatorPlatform? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.hasPrefix("@") else { return nil }
        if tiktokURL(trimmed) != nil { return .tiktok }
        if youtubeURL(trimmed) != nil { return .youtube }
        return nil
    }
    static func tiktokVideoURL(profile: URL, id: String) -> String? {
        guard let validated = tiktokURL(profile.absoluteString),
              id.range(of: #"^[0-9]{10,25}$"#, options: .regularExpression) != nil else { return nil }
        return validated.absoluteString + "/video/" + id
    }
    static func checkedRemoteItem(_ item: CreatorItem) -> CreatorPlatform? {
        if validVideoID(item.id), item.source == "https://www.youtube.com/watch?v=" + item.id { return .youtube }
        guard let c = URLComponents(string: item.source), c.scheme == "https", c.host == "www.tiktok.com",
              c.user == nil, c.password == nil, c.port == nil, c.query == nil, c.fragment == nil else { return nil }
        let parts = c.path.split(separator: "/")
        guard parts.count == 3, parts[1] == "video", parts[2] == Substring(item.id),
              let p = URL(string: "https://www.tiktok.com/" + String(parts[0])),
              tiktokVideoURL(profile: p, id: item.id) == item.source else { return nil }
        return .tiktok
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
            default:
                switch (a.timestamp, b.timestamp) {
                case let (x?, y?) where x != y: return order == .newest ? x > y : x < y
                case (_?, nil): return true
                case (nil, _?): return false
                default: break
                }
                return a.position == b.position ? a.id < b.id : a.position < b.position
            }
        }
    }
    static func selection(_ items: [CreatorItem], order: CreatorOrder, scope: CreatorScope) -> [CreatorItem] {
        Array(sorted(items, order: order).prefix(scope.limit))
    }
    static func safeText(_ value: String) -> String {
        value.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
    }
}
