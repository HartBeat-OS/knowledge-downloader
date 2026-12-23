import Foundation

/// Pure presentation policy. The caller supplies elapsed monotonic time only
/// after the native recording-start callback has confirmed the recording.
enum RecordingIndicatorPolicy {
    struct Sample: Equatable {
        let elapsed: String
        let bright: Bool
    }

    static func sample(elapsed seconds: TimeInterval, reduceMotion: Bool = false) -> Sample {
        let safe = seconds.isFinite ? min(max(0, seconds), Double(Int.max / 4)) : 0
        let whole = Int(safe)
        let remaining = whole % 60
        let minutes = whole / 60 % 60
        let hours = whole / 3600
        let elapsed = hours > 0 ? String(format: "%lld:%02lld:%02lld", Int64(hours), Int64(minutes), Int64(remaining)) :
            String(format: "%02lld:%02lld", Int64(minutes), Int64(remaining))
        // One full pulse per second, with the dot dim rather than disappearing.
        let bright = reduceMotion || safe - Double(whole) < 0.5
        return Sample(elapsed: elapsed, bright: bright)
    }
}
