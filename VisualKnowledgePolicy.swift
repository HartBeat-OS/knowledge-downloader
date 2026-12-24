import Foundation

enum VisualMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case smart = "Intelligent", fixed = "Fixed Interval", hybrid = "Hybrid"
    var id: String { rawValue }
    var usesChanges: Bool { self != .fixed }
    var usesInterval: Bool { self != .smart }
}
enum VisualSensitivity: String, CaseIterable, Identifiable, Codable, Sendable {
    case major = "Major changes", balanced = "Balanced", detailed = "Detailed"
    var id: String { rawValue }
    var threshold: Double {
        switch self { case .major: return 0.115; case .balanced: return 0.065; case .detailed: return 0.035 }
    }
}
enum VisualImageFormat: String, CaseIterable, Identifiable, Codable, Sendable {
    case jpeg = "JPEG", png = "PNG"
    var id: String { rawValue }
    var ext: String { self == .jpeg ? "jpg" : "png" }
}
struct VisualOptions: Codable, Sendable {
    let mode: VisualMode
    let sensitivity: VisualSensitivity
    let interval: Int
    let format: VisualImageFormat
    let recognizeText: Bool
    let timestampTranscript: Bool
    let zip: Bool

    static func saved(in defaults: UserDefaults = .standard) -> Self {
        func enabled(_ key: String) -> Bool { defaults.object(forKey: key) == nil || defaults.bool(forKey: key) }
        let interval = defaults.object(forKey: "ivkeInterval") == nil ? 10 : defaults.integer(forKey: "ivkeInterval")
        return Self(mode: VisualMode(rawValue: defaults.string(forKey: "ivkeMode") ?? "") ?? .smart,
                    sensitivity: VisualSensitivity(rawValue: defaults.string(forKey: "ivkeSensitivity") ?? "") ?? .balanced,
                    interval: min(600, max(1, interval)),
                    format: VisualImageFormat(rawValue: defaults.string(forKey: "ivkeFormat") ?? "") ?? .jpeg,
                    recognizeText: enabled("ivkeOCR"), timestampTranscript: enabled("ivkeTimestampTranscript"),
                    zip: enabled("ivkeZip"))
    }
}
// Finder behavior is a UI preference, deliberately excluded from the exported VisualOptions manifest.
enum VisualCompletionAction: Equatable {
    case open(URL)
    case reveal([URL])
}
enum VisualCompletionPolicy {
    static let openDestinationKey = "ivkeOpenDestinationAfterHarvest"
    static func openDestinationEnabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: openDestinationKey) == nil || defaults.bool(forKey: openDestinationKey)
    }
    static func singleAction(outputs: [URL], automatic: Bool, cancelled: Bool, enabled: Bool) -> VisualCompletionAction? {
        guard enabled, !cancelled, let first = outputs.first else { return nil }
        if outputs.count > 1 { return .reveal(outputs) }
        // A newly acquired video lives beside its package. For a standalone run, open the package itself.
        return .open(automatic ? first.deletingLastPathComponent() : first)
    }
    static func batchFolder(root: URL, finished: Bool, packagesSaved: Int, enabled: Bool) -> URL? {
        guard finished, packagesSaved > 0, enabled else { return nil }
        return root
    }
}
struct VisualFingerprint: Sendable {
    let pixels: [UInt8]
    let words: Set<String>
    // Grayscale distance includes spatially distributed, smaller changes.
    func difference(from other: Self) -> Double {
        guard pixels.count == other.pixels.count, !pixels.isEmpty else { return 1 }
        let total = zip(pixels, other.pixels).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
        return Double(total) / Double(pixels.count * 255)
    }
    func textDifference(from other: Self) -> Double {
        guard !words.isEmpty, !other.words.isEmpty else { return 0 }
        return 1 - Double(words.intersection(other.words).count) / Double(words.union(other.words).count)
    }
}
struct VisualDecision: Sendable {
    let reason: String
}
struct VisualSelector {
    let options: VisualOptions
    private var lastSaved: VisualFingerprint?
    private var previous: VisualFingerprint?
    private var lastSavedTime: Double = -.infinity
    private var nextInterval: Double = 0
    init(options: VisualOptions) { self.options = options }

    mutating func evaluate(time: Double, fingerprint: VisualFingerprint?) -> VisualDecision? {
        guard time.isFinite, time >= 0, time > lastSavedTime else { return nil }
        let scheduled = options.mode.usesInterval && time + 0.0001 >= nextInterval
        var reason: String?
        if lastSavedTime == -.infinity { reason = "initial" }
        else if scheduled { reason = "interval" }
        else if options.mode.usesChanges, let fingerprint, let saved = lastSaved, let previous {
            let change = fingerprint.difference(from: saved)
            let stability = fingerprint.difference(from: previous)
            let text = fingerprint.textDifference(from: saved)
            let threshold = options.sensitivity.threshold
            // Hold on a changed frame until two adjacent samples look similar.
            // Confirm text changes only if the underlying picture also changed.
            let stable = stability < max(0.012, threshold / 2)
            if stable && time - lastSavedTime >= 1 &&
                (change >= threshold || (options.recognizeText && text >= 0.35 && change >= threshold / 4)) {
                reason = change >= threshold ? "visual change" : "text change"
            }
        }
        previous = fingerprint
        guard let reason else { return nil }
        if scheduled {
            let interval = Double(max(1, options.interval))
            nextInterval = (floor(time / interval) + 1) * interval
        }
        lastSavedTime = time
        lastSaved = fingerprint
        return VisualDecision(reason: reason)
    }
}
enum VisualPolicy {
    static let maxDuration = 4.0 * 3600
    static let maxSnapshots = 2000
    static let maxInputs = 20
    static func valid(duration: Double, options: VisualOptions) -> Bool {
        guard duration.isFinite, duration > 0, duration <= maxDuration,
              (1...600).contains(options.interval) else { return false }
        return !options.mode.usesInterval || ceil(duration / Double(options.interval)) <= Double(maxSnapshots)
    }
    static func times(duration: Double, options: VisualOptions) -> [Double] {
        guard valid(duration: duration, options: options) else { return [] }
        let step = options.mode.usesChanges ? 1 : Double(options.interval)
        return Array(stride(from: 0.0, to: duration, by: step))
    }
    static func timecode(_ seconds: Double) -> String {
        let milliseconds = Int(max(0, seconds) * 1000)
        return String(format: "%02d-%02d-%02d-%03d", milliseconds / 3600000,
                      (milliseconds / 60000) % 60, (milliseconds / 1000) % 60, milliseconds % 1000)
    }
    static func filename(index: Int, time: Double, format: VisualImageFormat) -> String {
        String(format: "%04d", index) + "_" + timecode(time) + "." + format.ext
    }
}
