import Foundation
import Darwin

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

    // Visible names use the same case/normalization-insensitive numbered convention.
    private static func nameKey(_ name: String) -> String {
        name.precomposedStringWithCanonicalMapping.lowercased()
    }

    private static func numberedStem(_ base: String, _ number: Int) -> String {
        number == 1 ? base : base + " (\(number))"
    }

    // Reserve an entirely new folder atomically. A duplicate title never reuses
    // a previous download, even if the same source is harvested again.
    static func createNumberedDirectory(in root: URL, base: String) throws -> URL {
        let fm = FileManager.default
        guard try fm.attributesOfItem(atPath: root.path)[.type] as? FileAttributeType == .typeDirectory else {
            throw fail("The destination must be a real folder.")
        }
        let occupied = Set(try fm.contentsOfDirectory(atPath: root.path).map(nameKey))
        for number in 1...10000 {
            let name = numberedStem(base, number)
            guard !occupied.contains(nameKey(name)) else { continue }
            let candidate = root.appendingPathComponent(name, isDirectory: true)
            var code: Int32 = 0
            let result = candidate.path.withCString { path in
                let result = Darwin.mkdir(path, mode_t(0o700))
                if result != 0 { code = errno }
                return result
            }
            if result == 0 { return candidate }
            if code == EEXIST { continue }
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(code),
                          userInfo: [NSLocalizedDescriptionKey: "Could not create the output folder: " + name])
        }
        throw fail("Too many folders with the same name.")
    }

    // Reserve a common readable stem for every derivative of one screenshot.
    // Check all recognized suffixes, not just the currently selected formats.
    static func nextImageStem(in folder: URL, base: String, suffixes: [String]) throws -> String {
        let occupied = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path).map(nameKey))
        for number in 1...10000 {
            let stem = numberedStem(base, number)
            if suffixes.allSatisfy({ !occupied.contains(nameKey(stem + $0)) }) { return stem }
        }
        throw fail("Too many screenshots with the same name.")
    }

    static func nextTranscript(in folder: URL) throws -> URL {
        let names = Set(try FileManager.default.contentsOfDirectory(atPath: folder.path).map(nameKey))
        for n in 1...10000 {
            let candidate = numberedStem("transcript", n) + ".md"
            // Leave legacy numbered transcripts intact and do not reuse their ordinal.
            if n > 1 && names.contains(nameKey("transcript-local-\(n).md")) { continue }
            if !names.contains(nameKey(candidate)) { return folder.appendingPathComponent(candidate, isDirectory: false) }
        }
        throw fail("Too many transcripts in this folder.")
    }

    static func contains(_ child: URL, in root: URL) -> Bool {
        child.standardizedFileURL.resolvingSymlinksInPath().path.hasPrefix(root.standardizedFileURL.resolvingSymlinksInPath().path + "/")
    }
}
