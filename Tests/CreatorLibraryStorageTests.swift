import Foundation

@main
struct CreatorLibraryStorageTests {
    static func main() throws {
        let fm = FileManager.default
        let dest = fm.temporaryDirectory.appendingPathComponent("hartbeat-storage-test-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: dest, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: dest) } // Only this test-owned fixture tree.
        let identity = "creator-123"
        let platform = "TikTok"
        let legacyBase = dest.appendingPathComponent("Creator Libraries/TikTok", isDirectory: true)
        let legacy = legacyBase.appendingPathComponent(CreatorLibraryStorage.digest(Data(identity.utf8)), isDirectory: true)
        try fm.createDirectory(at: legacy, withIntermediateDirectories: true)
        let original = CreatorItem(id: "123", title: "How 25 AI Agents Run an Entire Car Dealership #tech #ai", source: "sample", date: "2026-12-20", duration: nil, position: 0, local: false)
        let second = CreatorItem(id: "456", title: "How 25 AI Agents Run an Entire Car Dealership", source: "sample2", date: nil, duration: nil, position: 1, local: false)
        let bytes = Data("fixture transcript".utf8)
        func fixture(_ dir: URL, item: CreatorItem, output: CreatorOutput) throws {
            try fm.createDirectory(at: dir, withIntermediateDirectories: false)
            try bytes.write(to: dir.appendingPathComponent("transcript.md"))
            let record = CreatorReceipt(item: item, output: output, completedAt: Date(), model: "test", transcriptSHA256: CreatorLibraryStorage.digest(bytes))
            try JSONEncoder().encode(record).write(to: dir.appendingPathComponent("metadata.json"))
            if output != .transcript { try Data("audio".utf8).write(to: dir.appendingPathComponent("audio.mp3")) }
            if output == .video { try Data("video".utf8).write(to: dir.appendingPathComponent("video.mp4")) }
        }
        let old = legacy.appendingPathComponent(CreatorLibraryStorage.digest(Data(original.id.utf8)) + "-video", isDirectory: true)
        try fixture(old, item: original, output: .video)
        let occupied = dest.appendingPathComponent("TikTok", isDirectory: true).appendingPathComponent("Other Creator", isDirectory: true)
        try fm.createDirectory(at: occupied, withIntermediateDirectories: true)
        let unrelated = occupied.appendingPathComponent("keep.txt")
        try bytes.write(to: unrelated)
        let named = try CreatorLibraryStorage.libraryRoot(destination: dest.path, platform: platform, identity: identity, name: "restructureai")
        precondition(named.root.path == dest.appendingPathComponent("TikTok/restructureai").path)
        precondition(named.legacy?.path == legacy.path)
        precondition(CreatorLibraryStorage.readIdentity(named.root) == CreatorLibraryIdentity(platform: platform, identity: identity), "Missing identity marker")
        let renamed = try CreatorLibraryStorage.libraryRoot(destination: dest.path, platform: platform, identity: identity, name: "Brand New Name")
        precondition(renamed.root.path == named.root.path, "Identity failed: \(renamed.root.path) != \(named.root.path)")
        let collision = try CreatorLibraryStorage.libraryRoot(destination: dest.path, platform: platform, identity: "another", name: "other creator")
        precondition(collision.root.lastPathComponent == "other creator (2)")
        precondition(fm.fileExists(atPath: unrelated.path))
        precondition(CreatorLibraryStorage.verifiedReceipt(original, root: named.root, legacy: named.legacy, output: .video) != nil)
        let target = try CreatorLibraryStorage.targetFolder(second, root: named.root, output: .video)
        precondition(target.lastPathComponent == "How 25 AI Agents Run an Entire Car Dealership")
        try fixture(target, item: second, output: .video)
        precondition(CreatorLibraryStorage.verifiedReceipt(second, root: named.root, legacy: named.legacy, output: .video) != nil)
        let changedTitle = CreatorItem(id: second.id, title: "New title", source: "sample2", date: nil, duration: nil, position: 1, local: false)
        precondition(CreatorLibraryStorage.verifiedReceipt(changedTitle, root: named.root, legacy: nil, output: .video) != nil)
        let another = try CreatorLibraryStorage.targetFolder(original, root: named.root, output: .video)
        precondition(another.lastPathComponent == target.lastPathComponent + " (2)")
        precondition(CreatorLibraryStorage.itemName(original, output: .audio).hasSuffix(" — Audio"))
        precondition(CreatorLibraryStorage.safeName("../..", fallback: "Untitled") == "Untitled")
        precondition(CreatorLibraryStorage.safeName("a/b:c\\d") == "a b c d")
        precondition(CreatorLibraryStorage.safeName("Great title #tag #another\nextra", video: true) == "Great title")
        precondition(CreatorLibraryStorage.safeName(String(repeating: "🎉", count: 100)).utf8.count <= 120)
        let link = CreatorLibraryStorage.transcriptLink(folder: target, root: named.root)
        precondition(link == "How%2025%20AI%20Agents%20Run%20an%20Entire%20Car%20Dealership/transcript.md")
        let legacyLink = CreatorLibraryStorage.transcriptLink(folder: old, root: named.root)
        precondition(legacyLink.hasPrefix("../../Creator%20Libraries/TikTok/"))
        let escaped = CreatorLibraryStorage.transcriptLink(folder: named.root.appendingPathComponent("Title (#1)"), root: named.root)
        precondition(escaped == "Title%20%28%231%29/transcript.md")
        let records = CreatorLibraryStorage.records(root: named.root, legacy: named.legacy)
        precondition(records.count == 2)
        // Damaged receipt must not be treated as complete and must not be overwritten.
        try Data("changed".utf8).write(to: target.appendingPathComponent("transcript.md"))
        precondition(CreatorLibraryStorage.verifiedReceipt(second, root: named.root, legacy: nil, output: .video) == nil)
        do { _ = try CreatorLibraryStorage.targetFolder(second, root: named.root, output: .video); preconditionFailure("Existing item overwritten") } catch {}
        let symlink = named.root.appendingPathComponent("external")
        try fm.createSymbolicLink(at: symlink, withDestinationURL: occupied)
        precondition(!CreatorLibraryStorage.childDirectories(named.root).contains(where: { $0.lastPathComponent == "external" }))
        let originalBytes = try Data(contentsOf: old.appendingPathComponent("transcript.md"))
        precondition(originalBytes == bytes)
        print("Creator library storage tests passed (friendly hierarchy, stable identity, collisions, safe names, legacy receipts/links, duplicate prevention, damaged receipts, symlinks).")
    }
}
