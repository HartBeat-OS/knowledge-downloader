import Foundation

/// Source labels describe provenance only; they never select a filesystem path,
/// launch an external command or grant permission to record.
struct CaptureSource {
    let name: String
    let platform: String
    let attribution: String

    static let suggestions = [
        "YouTube", "Facebook", "Instagram", "X", "TikTok", "LinkedIn",
        "Reddit", "Substack", "Website", "Landing Page", "Webinar Replay",
        "Live Webinar", "Online Course", "Zoom Meeting", "Other"
    ]
    static let domains: [(String, [String])] = [
        ("YouTube", ["youtube.com", "youtu.be"]),
        ("Instagram", ["instagram.com"]),
        ("TikTok", ["tiktok.com"]),
        ("Facebook", ["facebook.com", "fb.watch", "fb.com"]),
        ("X", ["x.com", "twitter.com"]),
        ("LinkedIn", ["linkedin.com"]),
        ("Reddit", ["reddit.com", "redd.it", "v.redd.it"]),
        ("Substack", ["substack.com"])
    ]

    static func detectedPlatform(for host: String) -> String? {
        let host = host.lowercased()
        return domains.first { entry in
            entry.1.contains { host == $0 || host.hasSuffix("." + $0) }
        }?.0
    }

    static func knownPlatform(named name: String) -> String? {
        domains.first { $0.0.caseInsensitiveCompare(name) == .orderedSame }?.0
    }

    static func validLabel(_ name: String) -> Bool {
        name.count <= 160 && name.rangeOfCharacter(from: .controlCharacters) == nil
    }

    /// Metadata only: does not fetch the supplied address.
    static func validReference(_ reference: String) -> Bool {
        if reference.isEmpty { return true }
        guard reference.rangeOfCharacter(from: .controlCharacters) == nil,
              let u = URL(string: reference),
              let scheme = u.scheme?.lowercased(), ["https", "http"].contains(scheme),
              let host = u.host, !host.isEmpty, u.user == nil, u.password == nil else { return false }
        return true
    }

    static func resolve(label: String, reference: String) -> CaptureSource {
        let name = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let host = URL(string: reference)?.host?.lowercased()
        let detected = host.flatMap { detectedPlatform(for: $0) }
        if let selected = knownPlatform(named: name) {
            return CaptureSource(name: selected, platform: selected,
                                 attribution: detected == selected ? "url_host_detected" : "user_selected")
        }
        if !name.isEmpty {
            return CaptureSource(name: name, platform: detected ?? "Screen Capture",
                                 attribution: "user_entered")
        }
        if let host = host, !host.isEmpty {
            return CaptureSource(name: detected ?? host, platform: detected ?? "Screen Capture",
                                 attribution: "url_host_detected")
        }
        return CaptureSource(name: "Unspecified", platform: "Screen Capture",
                             attribution: "unspecified")
    }

    /// Protect Markdown presentation of a user-entered single-line source label.
    var markdownName: String {
        let punctuation = CharacterSet(charactersIn: "\\`*_{}[]<>()#!|")
        return name.unicodeScalars.map { punctuation.contains($0) ? "\\" + String($0) : String($0) }.joined()
    }
}
