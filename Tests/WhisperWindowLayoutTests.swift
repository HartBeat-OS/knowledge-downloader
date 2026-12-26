import Foundation

@main
struct WhisperWindowLayoutTests {
    static func main() {
        let normal = CGRect(x: 0, y: 45, width: 1024, height: 699)
        let large = CGRect(x: 100, y: 90, width: 570, height: 705)
        let normalLimit = WhisperWindowLayout.limit(in: normal)
        let first = WhisperWindowLayout.fit(large, in: normalLimit)
        precondition(normalLimit.contains(first))
        let resized = CGRect(x: 0, y: 42, width: 640, height: 334)
        let smallLimit = WhisperWindowLayout.limit(in: resized)
        let second = WhisperWindowLayout.fit(first, in: smallLimit)
        precondition(smallLimit.contains(second))
        precondition(second.height == smallLimit.height)
        let external = CGRect(x: -900, y: -500, width: 800, height: 460)
        let externalLimit = WhisperWindowLayout.limit(in: external)
        precondition(externalLimit.contains(WhisperWindowLayout.fit(large, in: externalLimit)))
        let moved = CGRect(x: 20, y: 80, width: 400, height: 250)
        precondition(WhisperWindowLayout.fit(moved, in: normalLimit) == moved)
        precondition(WhisperWindowLayout.fit(second, in: smallLimit) == second)
        print("Whisper Model Manager frame layout tests passed (1024x768, reduced viewport, external display, stable position).")
    }
}
