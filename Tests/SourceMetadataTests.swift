import Foundation

@main
enum SourceMetadataTests {
    static func main() throws {
        let raw = "First line\n#Tech #AI #AI #日本語 #café\nC# https://example.com/#anchor"
        let metadata = SourceMetadata.extract(from: [
            "title": "Example #ai #Research",
            "description": raw,
            "hashtags": ["#TECH", "NewTag", "not a hashtag", "Café"],
            "tags": ["plain keyword", "#RealTag"]
        ])
        precondition(metadata.description == raw)
        precondition(metadata.hashtags == ["#Tech", "#AI", "#日本語", "#café", "#Research", "#NewTag", "#RealTag"])
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let description = folder.appendingPathComponent("description.txt")
        let hashtags = folder.appendingPathComponent("hashtags.txt")
        try SourceMetadata.extract(from: ["description": "  ", "tags": ["keyword"]]).writeSidecars(to: folder)
        precondition(!FileManager.default.fileExists(atPath: description.path))
        precondition(!FileManager.default.fileExists(atPath: hashtags.path))
        try metadata.writeSidecars(to: folder)
        let savedDescription = try String(contentsOf: description, encoding: .utf8)
        let savedHashtags = try String(contentsOf: hashtags, encoding: .utf8)
        precondition(savedDescription == raw)
        precondition(savedHashtags == metadata.hashtags.joined(separator: "\n") + "\n")
        try "User edit".write(to: description, atomically: true, encoding: .utf8)
        try metadata.writeSidecars(to: folder)
        let preserved = try String(contentsOf: description, encoding: .utf8)
        precondition(preserved == "User edit")
        let json = folder.appendingPathComponent("source.info.json")
        try JSONSerialization.data(withJSONObject: ["description": "One #Two", "title": "Example"]).write(to: json)
        precondition(SourceMetadata.readExtractorFile(json)?.hashtags == ["#Two"])
        precondition(SourceMetadata.readExtractorFile(folder.appendingPathComponent("missing.json")) == nil)
        print("Source metadata tests passed (verbatim description, explicit hashtags, Unicode, duplicates, absent metadata, existing sidecars).")
    }
}
