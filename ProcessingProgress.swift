import Foundation

// Comparisons are intentionally scoped to stages with a media timeline.
enum ManualTimeComparison: Sendable {
    case viewing, listening
    var description: String {
        switch self {
        case .viewing: return "manual viewing at 1×"
        case .listening: return "manual listening at 1×"
        }
    }
}

// One in-memory session per active operation. Only numeric work measurements
// and fixed stage labels are retained; no media, command output or telemetry.
struct ProcessingSnapshot: Sendable {
    let stage: String
    let item: String?
    let elapsed: TimeInterval
    let fraction: Double?
    let remaining: TimeInterval?
    let stale: Bool
    let mediaDuration: TimeInterval?
    let manualTimeComparison: ManualTimeComparison?
    let estimatedManualTimeSaved: TimeInterval?

    static func humanTime(_ seconds: TimeInterval) -> String {
        let minutes = Int(min(3599999, max(0, seconds.isFinite ? seconds : 0)) / 60)
        if minutes == 0 { return seconds > 0 ? "Under 1 min" : "0 min" }
        if minutes < 60 { return String(minutes) + " min" }
        return String(minutes / 60) + " hr " + String(minutes % 60) + " min"
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let n = Int(min(3599999, max(0, seconds.isFinite ? seconds : 0)))
        return String(format: "%02d:%02d:%02d", n / 3600, (n / 60) % 60, n % 60)
    }
}

// The lock protects all mutable fields. Worker threads report synchronously;
// the UI samples a snapshot once a second without blocking the worker.
final class ProcessingSession: @unchecked Sendable {
    private let lock = NSLock()
    private let started: TimeInterval
    private var stage: String
    private var item: String?
    private var stageStart: TimeInterval
    private var lastMeasurement: TimeInterval?
    private var completed: Double?
    private var total: Double?
    private var baseline: (Double, TimeInterval)?
    private var advances = 0
    private var duration: TimeInterval?
    private var manualComparison: ManualTimeComparison?

    init(_ stage: String, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        self.stage = stage
        started = now
        stageStart = now
    }

    func setItem(_ label: String?) {
        lock.lock(); defer { lock.unlock() }
        item = label
    }

    func begin(_ label: String, mediaDuration: TimeInterval? = nil,
               manualComparison: ManualTimeComparison? = nil,
               now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        lock.lock(); defer { lock.unlock() }
        stage = label
        stageStart = now
        completed = nil; total = nil; baseline = nil; advances = 0; lastMeasurement = nil
        duration = mediaDuration.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        self.manualComparison = manualComparison
    }

    func report(completed value: Double, total count: Double, allowRestart: Bool = false,
                now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        guard value.isFinite, count.isFinite, now.isFinite, count > 0, value >= 0, value <= count else { return }
        lock.lock(); defer { lock.unlock() }
        guard now >= stageStart else { return }
        if let old = completed, let oldTotal = total, oldTotal != count || value < old {
            guard allowRestart else { return }
            completed = nil; total = nil; baseline = nil; advances = 0; lastMeasurement = nil
        }
        if let old = completed, value <= old { return }
        if baseline == nil { baseline = (value, now) }
        else { advances += 1 }
        completed = value
        total = count
        lastMeasurement = now
    }

    func snapshot(now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> ProcessingSnapshot {
        lock.lock(); defer { lock.unlock() }
        let elapsed = max(0, now - started)
        let stale = lastMeasurement.map { now - $0 > 30 } ?? false
        var fraction: Double?
        var remaining: TimeInterval?
        if let completed, let total, let at = lastMeasurement {
            fraction = completed / total
            // No fake overall percentage or countdown. At least two measured
            // advances over >= 3 seconds, and a recent update, are required.
            if !stale, completed < total, let (first, since) = baseline,
               advances >= 2, at - since >= 3, completed > first {
                let eta = (total - completed) * (at - since) / (completed - first)
                if eta.isFinite && eta > 0 && eta < 86400 { remaining = eta }
            }
        }
        // This is a comparison to 1× playback of the covered portion only.
        // Do not sum video analysis and transcription, or claim actual labor saved.
        // No estimate for an unknown timeline, stale progress, or unrelated stage.
        var saved: TimeInterval?
        if manualComparison != nil, !stale, let duration, let fraction, fraction > 0 {
            saved = max(0, duration * fraction - max(0, now - stageStart))
        }
        return ProcessingSnapshot(stage: stage, item: item, elapsed: elapsed, fraction: fraction,
                                  remaining: remaining, stale: stale, mediaDuration: duration,
                                  manualTimeComparison: manualComparison, estimatedManualTimeSaved: saved)
    }
}

// Parse only explicitly recognized machine-readable progress; never interpret
// arbitrary transcript percentages or output paths as progress. Partial and
// oversized lines cannot grow unbounded or create false measurements.
struct ProgressLineBuffer {
    private var line = Data()
    private var discarding = false
    mutating func append(_ data: Data, emit: (String) -> Void) {
        for byte in data {
            if byte == 10 || byte == 13 {
                if !discarding && !line.isEmpty { emit(String(decoding: line, as: UTF8.self)) }
                line.removeAll(keepingCapacity: true); discarding = false
            } else if !discarding {
                if line.count < 4096 { line.append(byte) }
                else { line.removeAll(keepingCapacity: true); discarding = true }
            }
        }
    }
    mutating func finish(emit: (String) -> Void) {
        if !discarding && !line.isEmpty { emit(String(decoding: line, as: UTF8.self)) }
        line.removeAll(); discarding = false
    }
}

enum ProcessingSignals {
    // yt-dlp prints one progress record per stream, not an aggregate download.
    static let downloadArguments = ["--progress", "--newline", "--progress-template",
                                    "download:HB_DOWNLOAD|%(progress.downloaded_bytes)s|%(progress.total_bytes)s"]
    static func download(_ line: String, into session: ProcessingSession) {
        guard line.hasPrefix("HB_DOWNLOAD|") else { return }
        let fields = line.split(separator: "|", omittingEmptySubsequences: false)
        guard fields.count == 3, let bytes = Double(fields[1]), let total = Double(fields[2]) else { return }
        session.report(completed: bytes, total: total, allowRestart: true)
    }
    static func whisper(_ line: String, into session: ProcessingSession) {
        guard let marker = line.range(of: "whisper_print_progress_callback:"),
              let progress = line[marker.upperBound...].range(of: "progress ="),
              let percent = line[progress.upperBound...].firstIndex(of: "%"),
              let value = Double(line[progress.upperBound..<percent].trimmingCharacters(in: .whitespaces)) else { return }
        session.report(completed: value, total: 100)
    }
    static func ffmpeg(_ line: String, duration: Double, into session: ProcessingSession) {
        guard line.hasPrefix("out_time_us="), let micros = Double(line.dropFirst("out_time_us=".count)),
              micros.isFinite, micros >= 0, duration.isFinite, duration > 0 else { return }
        session.report(completed: min(duration, micros / 1_000_000), total: duration)
    }
}

enum ProcessingCommand {
    struct Result {
        let status: Int32
        let output: String
    }

    // Drain the combined pipe as the child runs. The previous command output
    // behavior is preserved for callers that need it; progress-only callers
    // may discard raw output entirely.
    static func run(_ executable: String, _ args: [String], collect: Bool = true,
                    onLine: ((String) -> Void)? = nil) throws -> Result {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe; process.standardError = pipe
        try process.run()
        var data = Data()
        var lines = ProgressLineBuffer()
        while true {
            let chunk = pipe.fileHandleForReading.availableData
            if chunk.isEmpty { break }
            if collect { data.append(chunk) }
            if let onLine { lines.append(chunk, emit: onLine) }
        }
        if let onLine { lines.finish(emit: onLine) }
        process.waitUntilExit()
        return Result(status: process.terminationStatus, output: String(decoding: data, as: UTF8.self))
    }

    static func checked(_ executable: String, _ args: [String], collect: Bool = true,
                        onLine: ((String) -> Void)? = nil) throws -> String {
        let result = try run(executable, args, collect: collect, onLine: onLine)
        guard result.status == 0 else {
            let message = collect ? String(result.output.suffix(900)) : URL(fileURLWithPath: executable).lastPathComponent + " failed (exit " + String(result.status) + ")."
            throw NSError(domain: "HartBeatDownloader", code: Int(result.status), userInfo: [NSLocalizedDescriptionKey: message])
        }
        return result.output
    }

    static func duration(_ file: String, ffmpeg: String) -> Double? {
        let probe = URL(fileURLWithPath: ffmpeg).deletingLastPathComponent().appendingPathComponent("ffprobe").path
        guard FileManager.default.isExecutableFile(atPath: probe),
              let text = try? checked(probe, ["-v", "error", "-show_entries", "format=duration",
                                             "-of", "default=noprint_wrappers=1:nokey=1", file]),
              let value = Double(text.trimmingCharacters(in: .whitespacesAndNewlines)),
              value.isFinite, value > 0 else { return nil }
        return value
    }

    @discardableResult
    static func ffmpeg(_ executable: String, _ args: [String], stage: String,
                       session: ProcessingSession?, collect: Bool = true) throws -> String {
        guard let session else { return try checked(executable, args, collect: collect) }
        session.begin(stage)
        let index = args.firstIndex(of: "-i")
        let duration = index.flatMap { $0 + 1 < args.count ? Self.duration(args[$0 + 1], ffmpeg: executable) : nil }
        guard let duration else { return try checked(executable, args, collect: collect) }
        session.begin(stage, mediaDuration: duration)
        return try checked(executable, ["-progress", "pipe:1", "-nostats"] + args, collect: collect) {
            ProcessingSignals.ffmpeg($0, duration: duration, into: session)
        }
    }

    @discardableResult
    static func whisper(_ executable: String, _ args: [String], wav: String, ffmpeg: String,
                        session: ProcessingSession?, collect: Bool = true) throws -> String {
        guard let session else { return try checked(executable, args, collect: collect) }
        session.begin("Transcribing audio locally with Whisper", mediaDuration: duration(wav, ffmpeg: ffmpeg), manualComparison: .listening)
        return try checked(executable, args + ["-pp"], collect: collect) {
            ProcessingSignals.whisper($0, into: session)
        }
    }
}
