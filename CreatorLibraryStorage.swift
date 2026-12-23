import Foundation
import CryptoKit

struct CreatorReceipt: Codable, Sendable {
    let item: CreatorItem
    let output: CreatorOutput
    let completedAt: Date
    let model: String
    let transcriptSHA256: String
}
struct CreatorLibraryIdentity: Codable, Equatable, Sendable {
    let platform: String
    let identity: String
}

enum CreatorLibraryStorage {
    private static let fm = FileManager.default
    private static let marker = ".creator-library.json"
    static func fail(_ message: String) -> NSError {
        NSError(domain: "HartBeatCreatorStorage", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    static func isSafeDirectory(_ url: URL) -> Bool {
        guard let v = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else { return false }
        return v.isDirectory == true && v.isSymbolicLink != true
    }
    static func regularData(_ url: URL) -> Data? {
        guard let v = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
              v.isRegularFile == true, v.isSymbolicLink != true else { return nil }
        return try? Data(contentsOf: url)
    }
    static func childDirectories(_ root: URL) -> [URL] {
        guard isSafeDirectory(root) else { return [] }
        guard let names = try? fm.contentsOfDirectory(atPath: root.path) else { return [] }
        return names.filter { !$0.hasPrefix(".") }.sorted()
            .map { root.appendingPathComponent($0, isDirectory: true) }
            .filter { isSafeDirectory($0) }
    }
    static func directory(_ url: URL) throws {
        if fm.fileExists(atPath: url.path) {
            guard isSafeDirectory(url) else { throw fail("Unexpected destination path: " + url.lastPathComponent) }
        } else {
            try fm.createDirectory(at: url, withIntermediateDirectories: false)
        }
    }
    // Metadata is untrusted. Names are single bounded filename components, not paths.
    static func safeName(_ raw: String, fallback: String = "Untitled", video: Bool = false) -> String {
        let first = video ? raw.components(separatedBy: .newlines).first ?? "" : raw
        let plain = video ? first.replacingOccurrences(of: #"(^|\s)#[^\s]+"#, with: " ", options: .regularExpression) : first
        let invalid = CharacterSet.controlCharacters.union(CharacterSet(charactersIn: "/\\:*?\"<>|"))
        let cleaned = plain.precomposedStringWithCanonicalMapping.unicodeScalars.map { invalid.contains($0) || CharacterSet.illegalCharacters.contains($0) ? " " : String($0) }.joined()
        let trimmed = cleaned.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        var bounded = ""
        for character in trimmed {
            if bounded.utf8.count + String(character).utf8.count > 120 { break }
            bounded.append(character)
        }
        bounded = bounded.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        return bounded.isEmpty ? fallback : bounded
    }
    static func itemName(_ item: CreatorItem, output: CreatorOutput) -> String {
        let name = safeName(item.title, fallback: item.local ? "Untitled media" : "Untitled video", video: !item.local)
        switch output {
        case .video: return name
        case .audio: return name + " — Audio"
        case .transcript: return item.local ? name : name + " — Transcript"
        }
    }
    static func readIdentity(_ root: URL) -> CreatorLibraryIdentity? {
        guard isSafeDirectory(root), let data = regularData(root.appendingPathComponent(marker)) else { return nil }
        return try? JSONDecoder().decode(CreatorLibraryIdentity.self, from: data)
    }
    // Only reuse a folder with the matching private identity marker. Never claim unrelated existing directories.
    static func libraryRoot(destination: String, platform: String, identity: String, name: String) throws -> (root: URL, legacy: URL?) {
        guard ["YouTube", "TikTok", "Local"].contains(platform), !identity.isEmpty else { throw fail("Invalid library identity.") }
        let dest = URL(fileURLWithPath: destination).standardizedFileURL.resolvingSymlinksInPath()
        try fm.createDirectory(at: dest, withIntermediateDirectories: true)
        let platformDir = dest.appendingPathComponent(platform, isDirectory: true)
        try directory(platformDir)
        let oldBase = dest.appendingPathComponent("Creator Libraries", isDirectory: true)
        let oldPlatform = oldBase.appendingPathComponent(platform, isDirectory: true)
        let old = oldPlatform.appendingPathComponent(digest(Data(identity.utf8)), isDirectory: true)
        let legacy = isSafeDirectory(oldBase) && isSafeDirectory(oldPlatform) && isSafeDirectory(old) ? old : nil
        let expected = CreatorLibraryIdentity(platform: platform, identity: identity)
        if let existing = childDirectories(platformDir).first(where: { readIdentity($0) == expected }) { return (existing, legacy) }
        let base = safeName(name, fallback: platform == "Local" ? "Local media" : "Unknown creator")
        let chosen = try unusedName(root: platformDir, base: base)
        try fm.createDirectory(at: chosen, withIntermediateDirectories: false)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(expected).write(to: chosen.appendingPathComponent(marker), options: .withoutOverwriting)
        return (chosen, legacy)
    }
    // Case and normalization insensitive even on case-sensitive volumes. No overwrite.
    static func unusedName(root: URL, base: String) throws -> URL {
        guard isSafeDirectory(root) else { throw fail("Invalid library folder.") }
        let names = try fm.contentsOfDirectory(atPath: root.path)
        func key(_ name: String) -> String { name.precomposedStringWithCanonicalMapping.lowercased() }
        let occupied = Set(names.map(key))
        for n in 1...10000 {
            let name = n == 1 ? base : base + " (\(n))"
            if !occupied.contains(key(name)) { return root.appendingPathComponent(name, isDirectory: true) }
        }
        throw fail("Too many folders with the same name.")
    }
    static func readReceipt(_ dir: URL) -> CreatorReceipt? {
        guard isSafeDirectory(dir), let data = regularData(dir.appendingPathComponent("metadata.json")) else { return nil }
        return try? JSONDecoder().decode(CreatorReceipt.self, from: data)
    }
    static func validReceipt(_ dir: URL, saved: CreatorReceipt) -> Bool {
        guard let transcript = regularData(dir.appendingPathComponent("transcript.md")), !transcript.isEmpty,
              digest(transcript) == saved.transcriptSHA256 else { return false }
        for name in saved.output == .video ? ["video.mp4", "audio.mp3"] : saved.output == .audio ? ["audio.mp3"] : [] {
            guard let size = try? dir.appendingPathComponent(name).resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey]),
                  size.isRegularFile == true, size.isSymbolicLink != true, (size.fileSize ?? 0) > 0 else { return false }
        }
        return true
    }
    static func matchingFolder(_ item: CreatorItem, root: URL, output: CreatorOutput) -> URL? {
        childDirectories(root).first { dir in
            guard let saved = readReceipt(dir) else { return false }
            return saved.item.id == item.id && saved.output == output
        }
    }
    static func verifiedReceipt(_ item: CreatorItem, root: URL, legacy: URL?, output: CreatorOutput) -> CreatorReceipt? {
        if let folder = matchingFolder(item, root: root, output: output), let saved = readReceipt(folder), validReceipt(folder, saved: saved) { return saved }
        if let legacy, isSafeDirectory(legacy) {
            let old = legacy.appendingPathComponent(digest(Data(item.id.utf8)) + "-" + output.folder, isDirectory: true)
            if let saved = readReceipt(old), saved.item.id == item.id, saved.output == output, validReceipt(old, saved: saved) { return saved }
        }
        return nil
    }
    static func targetFolder(_ item: CreatorItem, root: URL, output: CreatorOutput) throws -> URL {
        if matchingFolder(item, root: root, output: output) != nil { throw fail("Existing item needs review; nothing overwritten.") }
        return try unusedName(root: root, base: itemName(item, output: output))
    }
    static func records(root: URL, legacy: URL?) -> [(folder: URL, receipt: CreatorReceipt)] {
        var seen = Set<String>()
        var result: [(folder: URL, receipt: CreatorReceipt)] = []
        for parent in [root] + (legacy.map { [$0] } ?? []) {
            for dir in childDirectories(parent) {
                guard let saved = readReceipt(dir), validReceipt(dir, saved: saved) else { continue }
                if parent.standardizedFileURL.path != root.standardizedFileURL.path && dir.lastPathComponent != digest(Data(saved.item.id.utf8)) + "-" + saved.output.folder { continue }
                if seen.insert(saved.item.id + ":" + saved.output.folder).inserted { result.append((dir, saved)) }
            }
        }
        return result.sorted {
            if $0.receipt.item.date != $1.receipt.item.date { return ($0.receipt.item.date ?? "") > ($1.receipt.item.date ?? "") }
            return $0.receipt.item.id < $1.receipt.item.id
        }
    }
    // Encode each path component to protect spaces, parentheses, hashes, and Unicode in Markdown.
    static func transcriptLink(folder: URL, root: URL) -> String {
        let components: [String]
        if folder.deletingLastPathComponent().standardizedFileURL.path == root.standardizedFileURL.path {
            components = [folder.lastPathComponent, "transcript.md"]
        } else {
            let old = folder.deletingLastPathComponent()
            components = ["..", "..", "Creator Libraries", old.deletingLastPathComponent().lastPathComponent, old.lastPathComponent, folder.lastPathComponent, "transcript.md"]
        }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        return components.map { $0.addingPercentEncoding(withAllowedCharacters: allowed) ?? "" }.joined(separator: "/")
    }
}
