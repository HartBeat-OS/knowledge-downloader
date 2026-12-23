import Foundation

@main
struct ProcessingProgressTests {
    static func main() throws {
        let session = ProcessingSession("Preparing", now: 100)
        precondition(session.snapshot(now: 103).elapsed == 3)
        precondition(session.snapshot(now: 103).fraction == nil)
        session.setItem("Video 1 of 3")
        session.begin("Frames", mediaDuration: 120, now: 104)
        session.report(completed: 0, total: 100, now: 104)
        session.report(completed: 10, total: 100, now: 106)
        precondition(session.snapshot(now: 106).remaining == nil)
        session.report(completed: 20, total: 100, now: 108)
        let measured = session.snapshot(now: 108)
        precondition(measured.fraction == 0.2 && measured.remaining == 16)
        precondition(measured.item == "Video 1 of 3" && measured.mediaDuration == 120)
        precondition(measured.elapsed == 8)
        session.report(completed: .nan, total: 100, now: 109)
        session.report(completed: 101, total: 100, now: 109)
        session.report(completed: 5, total: 100, now: 109)
        precondition(session.snapshot(now: 109).fraction == 0.2)
        precondition(session.snapshot(now: 139).stale)
        precondition(session.snapshot(now: 139).remaining == nil)
        session.begin("Compressing", now: 140)
        precondition(session.snapshot(now: 141).fraction == nil)
        precondition(session.snapshot(now: 141).elapsed == 41)
        session.begin("Download", now: 142)
        session.report(completed: 50, total: 100, now: 143)
        session.report(completed: 1, total: 25, allowRestart: true, now: 144)
        precondition(session.snapshot(now: 144).fraction == 0.04 && session.snapshot(now: 144).remaining == nil)
        precondition(ProcessingSnapshot.clock(3661) == "01:01:01")

        let savings = ProcessingSession("Preparing", now: 0)
        savings.begin("Visual analysis", mediaDuration: 3600, manualComparison: .viewing, now: 10)
        precondition(savings.snapshot(now: 11).estimatedManualTimeSaved == nil)
        savings.report(completed: 600, total: 3600, now: 70)
        precondition(savings.snapshot(now: 70).estimatedManualTimeSaved == 540)
        precondition(savings.snapshot(now: 101).estimatedManualTimeSaved == nil)
        savings.begin("Transcribing", mediaDuration: 3600, manualComparison: .listening, now: 110)
        savings.report(completed: 1, total: 100, now: 160)
        precondition(savings.snapshot(now: 160).estimatedManualTimeSaved == 0)
        savings.report(completed: 50, total: 100, now: 170)
        precondition(savings.snapshot(now: 170).estimatedManualTimeSaved == 1740)
        savings.begin("ZIP", now: 171)
        precondition(savings.snapshot(now: 172).estimatedManualTimeSaved == nil)
        savings.begin("Unknown audio", manualComparison: .listening, now: 173)
        savings.report(completed: 50, total: 100, now: 174)
        precondition(savings.snapshot(now: 174).estimatedManualTimeSaved == nil)
        savings.begin("FFmpeg", mediaDuration: 3600, now: 175)
        savings.report(completed: 50, total: 100, now: 176)
        precondition(savings.snapshot(now: 176).estimatedManualTimeSaved == nil)
        precondition(ProcessingSnapshot.humanTime(3660) == "1 hr 1 min")
        precondition(ProcessingSnapshot.humanTime(59) == "Under 1 min")

        let parsed = ProcessingSession("Download")
        ProcessingSignals.download("HB_DOWNLOAD|100|200", into: parsed)
        precondition(parsed.snapshot().fraction == 0.5)
        ProcessingSignals.download("HB_DOWNLOAD|100|NA", into: parsed)
        precondition(parsed.snapshot().fraction == 0.5)
        parsed.begin("Whisper")
        ProcessingSignals.whisper("Speech contains 99%", into: parsed)
        precondition(parsed.snapshot().fraction == nil)
        ProcessingSignals.whisper("whisper_print_progress_callback: progress =  45%", into: parsed)
        precondition(parsed.snapshot().fraction == 0.45)
        parsed.begin("FFmpeg")
        ProcessingSignals.ffmpeg("out_time_us=2500000", duration: 10, into: parsed)
        precondition(parsed.snapshot().fraction == 0.25)
        ProcessingSignals.ffmpeg("out_time_us=N/A", duration: 10, into: parsed)
        precondition(parsed.snapshot().fraction == 0.25)

        var buffer = ProgressLineBuffer(), lines: [String] = []
        buffer.append(Data("HB_DOWN".utf8)) { lines.append($0) }
        buffer.append(Data("LOAD|5|10\rnext\n".utf8)) { lines.append($0) }
        buffer.append(Data((String(repeating: "x", count: 5000) + "\nvalid").utf8)) { lines.append($0) }
        buffer.finish { lines.append($0) }
        precondition(lines == ["HB_DOWNLOAD|5|10", "next", "valid"])
        var observed: [String] = []
        let output = try ProcessingCommand.checked("/bin/sh", ["-c", "printf 'first\\nsecond\\n'"]) { observed.append($0) }
        precondition(output == "first\nsecond\n" && observed == ["first", "second"])
        let discardedOutput = try ProcessingCommand.checked("/bin/sh", ["-c", "printf 'private\\n'"], collect: false)
        precondition(discardedOutput.isEmpty)
        print("Processing timer, stage ETA, estimated human time savings, invalid/stale measurements, stream reset, progress parsing and command-draining tests passed.")
    }
}
