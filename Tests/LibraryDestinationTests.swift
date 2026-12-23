import Foundation

@main
struct LibraryDestinationTests {
    static func main() throws {
        let fm = FileManager.default
        let base = fm.temporaryDirectory.appendingPathComponent("hartbeat-library-tests-" + UUID().uuidString)
        try fm.createDirectory(at: base, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: base) }
        let master = base.appendingPathComponent("Downloads", isDirectory: true)
        try fm.createDirectory(at: master, withIntermediateDirectories: false)
        let root = LibraryDestination.library(in: master.path)
        precondition(root.lastPathComponent == "HartBeat_OS_Knowledge_Harvester_Library")
        precondition(LibraryDestination.master(from: root.path) == master.path)
        precondition(LibraryDestination.restoredMaster(saved: nil, legacy: nil, downloads: master.path) == master.path)
        precondition(LibraryDestination.restoredMaster(saved: nil, legacy: master.appendingPathComponent("HartBeatOS-Knowledge-Library").path, downloads: "/unused") == master.path)
        precondition(LibraryDestination.restoredMaster(saved: nil, legacy: master.appendingPathComponent("HartBeatOS-Research-Videos").path, downloads: "/unused") == master.path)
        let custom = base.appendingPathComponent("Custom folder", isDirectory: true)
        try fm.createDirectory(at: custom, withIntermediateDirectories: false)
        precondition(LibraryDestination.restoredMaster(saved: nil, legacy: custom.path, downloads: master.path) == custom.path)
        precondition(LibraryDestination.restoredMaster(saved: custom.path, legacy: master.path, downloads: master.path) == custom.path)
        let former = master.appendingPathComponent("HartBeatOS-Knowledge-Library")
        try fm.createDirectory(at: former, withIntermediateDirectories: false)
        let oldFile = former.appendingPathComponent("keep.txt"); try Data("old".utf8).write(to: oldFile)
        let prepared = try LibraryDestination.prepare(root)
        precondition(prepared.path == root.resolvingSymlinksInPath().path)
        precondition(try! LibraryDestination.prepare(root).path == prepared.path)
        precondition(fm.fileExists(atPath: oldFile.path))
        let first = try LibraryDestination.nextTranscript(in: prepared)
        precondition(first.lastPathComponent == "transcript.md" && !first.hasDirectoryPath)
        try Data("keep".utf8).write(to: first)
        let next = try LibraryDestination.nextTranscript(in: prepared)
        precondition(next.lastPathComponent == "transcript-local-2.md")
        precondition(LibraryDestination.contains(first, in: prepared))
        precondition(!LibraryDestination.contains(oldFile, in: prepared))
        // New still images have a distinct branded-library subfolder, with no migration.
        let legacyShots = prepared.appendingPathComponent("ScreenCaptures", isDirectory: true)
        try fm.createDirectory(at: legacyShots, withIntermediateDirectories: false)
        let oldShot = legacyShots.appendingPathComponent("old.png")
        let original = Data("sentinel older screenshot".utf8)
        try original.write(to: oldShot)
        let shots = try LibraryDestination.screenShotsFolder(path: prepared.path)
        precondition(shots.lastPathComponent == "Screen Shots")
        precondition(shots.deletingLastPathComponent().path == prepared.path)
        let reused = try LibraryDestination.screenShotsFolder(path: prepared.path)
        precondition(reused.path == shots.path)
        let newShot = shots.appendingPathComponent("new.png")
        try Data("sentinel new screenshot".utf8).write(to: newShot)
        let retained = try Data(contentsOf: oldShot)
        precondition(retained == original)
        precondition(fm.fileExists(atPath: newShot.path))
        let collisionMaster = base.appendingPathComponent("Screenshot collisions", isDirectory: true)
        try fm.createDirectory(at: collisionMaster, withIntermediateDirectories: false)
        let collisionRoot = try LibraryDestination.prepare(LibraryDestination.library(in: collisionMaster.path))
        let collision = collisionRoot.appendingPathComponent("Screen Shots", isDirectory: false)
        func rejectShots() {
            do { _ = try LibraryDestination.screenShotsFolder(path: collisionRoot.path); fatalError("Accepted unsafe screenshot destination") }
            catch {}
        }
        try original.write(to: collision)
        rejectShots()
        let collisionData = try Data(contentsOf: collision)
        precondition(collisionData == original)
        try fm.removeItem(at: collision)
        try fm.createSymbolicLink(at: collision, withDestinationURL: legacyShots)
        rejectShots()
        let stillRetained = try Data(contentsOf: oldShot)
        precondition(stillRetained == original)
        print("Screen Shots folder tests passed (exact name, reuse, legacy preservation, file and symlink rejection).")
        // Reject missing master, file collision and symlinks without deleting anything.
        func reject(_ url: URL) {
            do { _ = try LibraryDestination.prepare(url); fatalError("Accepted unsafe destination") }
            catch {}
        }
        let missing = base.appendingPathComponent("missing")
        reject(LibraryDestination.library(in: missing.path))
        precondition(!fm.fileExists(atPath: missing.path))
        let customRoot = LibraryDestination.library(in: custom.path)
        try Data("collision".utf8).write(to: URL(fileURLWithPath: customRoot.path, isDirectory: false))
        reject(customRoot)
        precondition(fm.fileExists(atPath: customRoot.path))
        try fm.removeItem(at: customRoot)
        try fm.createSymbolicLink(at: customRoot, withDestinationURL: prepared)
        reject(customRoot)
        precondition(fm.fileExists(atPath: first.path))
        print("Branded library destination tests passed (default, custom, migration, no nesting, reuse, distinct transcripts, missing master, file and symlink rejection).")
    }
}
