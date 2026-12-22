import Foundation

// The user controls the parent location; the app controls the library name.
enum LibraryDestination {
    static let name = "HartBeat_OS_Knowledge_Harvester_Library"
    static let screenShotsName = "Screen Shots"
    static let masterKey = "knowledgeHarvesterMasterDestination"
    static let legacyKey = "videoDestination"
    private static let formerNames = ["HartBeatOS-Knowledge-Library", "HartBeatOS-Research-Videos"]

    static func master(from selected: String, legacy: Bool = false) -> String {
        let url = URL(fileURLWithPath: selected, isDirectory: true).standardizedFileURL
        if url.lastPathComponent == name || (legacy && formerNames.contains(url.lastPathComponent)) {
            return url.deletingLastPathComponent().path
        }
        return url.path
    }

    static func restoredMaster(saved: String?, legacy: String?, downloads: String) -> String {
        if let saved, saved.hasPrefix("/") { return master(from: saved) }
        if let legacy, legacy.hasPrefix("/") { return master(from: legacy, legacy: true) }
        return master(from: downloads)
    }

    static func library(in master: String) -> URL {
        URL(fileURLWithPath: master, isDirectory: true).standardizedFileURL
            .appendingPathComponent(name, isDirectory: true)
    }

    private static func fail(_ message: String) -> NSError {
        NSError(domain: "HartBeatLibraryDestination", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    // Do not create missing parent volumes, follow a substituted library symlink,
    // rename old folders, or overwrite files. The chosen master must exist.
    static func prepare(_ library: URL) throws -> URL {
        let fm = FileManager.default
        let requested = library.standardizedFileURL
        guard requested.lastPathComponent == name else { throw fail("Invalid Knowledge Harvester library name.") }
        let parent = requested.deletingLastPathComponent().resolvingSymlinksInPath()
        var isDirectory: ObjCBool = false
        guard fm.fileExists(atPath: parent.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw fail("Master destination is unavailable. Reconnect the volume or choose another folder.")
        }
        let root = parent.appendingPathComponent(name, isDirectory: true)
        if let attributes = try? fm.attributesOfItem(atPath: root.path) {
            guard attributes[.type] as? FileAttributeType == .typeDirectory else {
                throw fail("The branded library path must be a real folder, not a file or symbolic link.")
            }
        } else {
            try fm.createDirectory(at: root, withIntermediateDirectories: false)
        }
        guard let type = try fm.attributesOfItem(atPath: root.path)[.type] as? FileAttributeType,
              type == .typeDirectory else { throw fail("The branded library path is not a real folder.") }
        // Case-insensitive filesystems may otherwise accept an existing differently named folder.
        let entries = try fm.contentsOfDirectory(atPath: parent.path)
        guard entries.contains(name) else { throw fail("Rename the existing library to the exact branded name or choose another master destination.") }
        return root
    }

    static func prepare(path: String) throws -> URL {
        try prepare(URL(fileURLWithPath: path, isDirectory: true))
    }

    // New screenshots use the fixed new name. Leave any older ScreenCaptures
    // directory and its contents completely untouched.
    static func screenShotsFolder(path: String) throws -> URL {
        let fm = FileManager.default
        let root = try prepare(path: path)
        let folder = root.appendingPathComponent(screenShotsName, isDirectory: true)
        if let attributes = try? fm.attributesOfItem(atPath: folder.path) {
            guard attributes[.type] as? FileAttributeType == .typeDirectory else {
                throw fail("Screen Shots must be a real folder inside the knowledge library.")
            }
        } else {
            try fm.createDirectory(at: folder, withIntermediateDirectories: false)
        }
        guard try fm.attributesOfItem(atPath: folder.path)[.type] as? FileAttributeType == .typeDirectory,
              try fm.contentsOfDirectory(atPath: root.path).contains(screenShotsName) else {
            throw fail("Screen Shots must be a real folder with the exact name inside the knowledge library.")
        }
        return folder
    }

    static func nextTranscript(in folder: URL) throws -> URL {
        let names = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path).map { $0.lowercased() })
        for n in 1...10000 {
            let candidate = n == 1 ? "transcript.md" : "transcript-local-\(n).md"
            if !names.contains(candidate) { return folder.appendingPathComponent(candidate, isDirectory: false) }
        }
        throw fail("Too many transcripts in this folder.")
    }

    static func contains(_ child: URL, in root: URL) -> Bool {
        child.standardizedFileURL.resolvingSymlinksInPath().path.hasPrefix(root.standardizedFileURL.resolvingSymlinksInPath().path + "/")
    }
}
