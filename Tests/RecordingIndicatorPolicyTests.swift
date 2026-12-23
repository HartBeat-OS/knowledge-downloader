import Foundation

@main
struct RecordingIndicatorPolicyTests {
    static func main() {
        func expect(_ elapsed: TimeInterval, _ label: String, _ bright: Bool, reduceMotion: Bool = false) {
            let sample = RecordingIndicatorPolicy.sample(elapsed: elapsed, reduceMotion: reduceMotion)
            precondition(sample.elapsed == label && sample.bright == bright)
        }
        expect(0, "00:00", true)
        expect(0.49, "00:00", true)
        expect(0.5, "00:00", false)
        expect(0.99, "00:00", false)
        expect(1, "00:01", true)
        expect(59.5, "00:59", false)
        expect(60, "01:00", true)
        expect(155.2, "02:35", true)
        expect(3599, "59:59", true)
        expect(3600, "1:00:00", true)
        expect(3661.5, "1:01:01", false)
        expect(360000, "100:00:00", true)
        expect(-1, "00:00", true)
        expect(.infinity, "00:00", true)
        expect(.nan, "00:00", true)
        expect(42.5, "00:42", true, reduceMotion: true)
        precondition(!RecordingIndicatorPolicy.sample(elapsed: .greatestFiniteMagnitude).elapsed.isEmpty)
        print("Recording indicator tests passed (clock boundaries, pulse, invalid time, long recordings, reduced motion).")
    }
}
