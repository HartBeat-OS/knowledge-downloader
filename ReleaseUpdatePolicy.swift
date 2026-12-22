import Foundation

/// Pure policy: only strict numeric stable version tags are comparable.
struct StableReleaseVersion: Equatable, Comparable {
    let major: Int
    let minor: Int
    let patch: Int

    init?(_ text: String) {
        let pattern = #"^v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$"#
        guard let expression = try? NSRegularExpression(pattern: pattern),
              let match = expression.firstMatch(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text)),
              match.range == NSRange(text.startIndex..<text.endIndex, in: text),
              let a = Range(match.range(at: 1), in: text),
              let b = Range(match.range(at: 2), in: text),
              let c = Range(match.range(at: 3), in: text),
              let x = Int(text[a]), let y = Int(text[b]), let z = Int(text[c]) else { return nil }
        major = x; minor = y; patch = z
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        return lhs.patch < rhs.patch
    }
    var label: String { "v\(major).\(minor).\(patch)" }
}

struct InstalledRelease {
    let version: String
    let build: String
    let candidate: String

    init(version: String, build: String, candidate: String) {
        self.version = version; self.build = build; self.candidate = candidate
    }
    init(bundle: Bundle = .main) {
        self.init(version: bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
                  build: bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "",
                  candidate: bundle.object(forInfoDictionaryKey: "HartBeatReleaseCandidate") as? String ?? "")
    }
    var label: String { version.isEmpty ? "Unknown" : "v" + version }
    var detail: String {
        [candidate, build.isEmpty ? "" : "build " + build].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

enum ReleaseCheckResult: Equatable {
    case checking
    case available(String)
    case current(String)
    case newer(String)
    case unavailable(String)
}

enum ReleaseUpdatePolicy {
    static let endpoint = URL(string: "https://api.github.com/repos/HartBeat-OS/knowledge-downloader/releases/latest")!
    static let releasePage = URL(string: "https://github.com/HartBeat-OS/knowledge-downloader/releases/latest")!

    private struct Response: Decodable {
        let tag_name: String
        let draft: Bool
        let prerelease: Bool
    }

    static func evaluate(status: Int, data: Data, installed: InstalledRelease) -> ReleaseCheckResult {
        if status == 404 {
            return .unavailable("No public stable release is accessible. The repository may be private or a stable release may not exist yet.")
        }
        if status == 403 || status == 429 {
            return .unavailable("GitHub denied access or rate-limited the request. Try again later.")
        }
        guard status == 200 else { return .unavailable("GitHub returned HTTP \(status). Try again later.") }
        guard data.count <= 1_000_000,
              let response = try? JSONDecoder().decode(Response.self, from: data),
              !response.draft, !response.prerelease,
              let latest = StableReleaseVersion(response.tag_name),
              let local = StableReleaseVersion(installed.version) else {
            return .unavailable("The published release or installed version could not be verified.")
        }
        if latest > local || (latest == local && !installed.candidate.isEmpty) {
            return .available(latest.label)
        }
        if latest == local { return .current(latest.label) }
        return .newer(latest.label)
    }
}
