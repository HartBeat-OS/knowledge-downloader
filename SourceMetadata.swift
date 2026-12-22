import Foundation

/// Source-provided metadata only. Never invent keywords or retain the raw extractor payload.
struct SourceMetadata {
    let description: String?
    let hashtags: [String]

    static func extract(from fields: [String: Any]) -> SourceMetadata {
        let description = fields["description"] as? String
        let title = fields["title"] as? String
        let explicit = fields["hashtags"] as? [String] ?? []
        // Ordinary extractor tags are keywords, not necessarily published hashtags.
        let tags = (fields["tags"] as? [String] ?? []).filter {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("#")
        }
        let pattern = #"(?<![\p{L}\p{M}\p{N}_#/])#[\p{L}\p{M}\p{N}_]+"#
        let regex = try! NSRegularExpression(pattern: pattern)
        var result: [String] = [], seen = Set<String>()
        func append(_ tag: String) {
            let key = tag.precomposedStringWithCanonicalMapping.lowercased()
            if seen.insert(key).inserted { result.append(tag) }
        }
        for text in [description, title].compactMap({ $0 }) {
            // URL fragments are not social hashtags.
            let clean = text.replacingOccurrences(of: #"(?i)https?://[^\s]+"#, with: " ", options: .regularExpression)
            for match in regex.matches(in: clean, range: NSRange(clean.startIndex..., in: clean)) {
                if let range = Range(match.range, in: clean) { append(String(clean[range])) }
            }
        }
        for raw in explicit + tags {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            let tag = trimmed.hasPrefix("#") ? trimmed : "#" + trimmed
            if tag.range(of: #"^#[\p{L}\p{M}\p{N}_]+$"#, options: .regularExpression) != nil {
                append(tag)
            }
        }
        return SourceMetadata(description: description, hashtags: result)
    }

    static func readExtractorFile(_ url: URL) -> SourceMetadata? {
        guard let data = try? Data(contentsOf: url),
              let fields = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        return extract(from: fields)
    }

    /// Missing source data produces no file. Preserve existing sidecars and user edits.
    func writeSidecars(to directory: URL) throws {
        func writeIfMissing(_ body: String, name: String) throws {
            let file = directory.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: file.path) { return }
            try Data(body.utf8).write(to: file, options: .withoutOverwriting)
        }
        if let description, !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            try writeIfMissing(description, name: "description.txt")
        }
        if !hashtags.isEmpty {
            try writeIfMissing(hashtags.joined(separator: "\n") + "\n", name: "hashtags.txt")
        }
    }
}
