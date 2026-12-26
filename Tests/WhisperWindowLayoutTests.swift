import Foundation
import CoreGraphics

@main
struct WhisperWindowLayoutTests {
    static func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
        CGRect(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
    }

    static func contains(_ outer: CGRect, _ inner: CGRect) -> Bool {
        inner.origin.x >= outer.origin.x && inner.origin.y >= outer.origin.y &&
            inner.origin.x + inner.size.width <= outer.origin.x + outer.size.width &&
            inner.origin.y + inner.size.height <= outer.origin.y + outer.size.height
    }

    static func same(_ a: CGRect, _ b: CGRect) -> Bool {
        a.origin.x == b.origin.x && a.origin.y == b.origin.y &&
            a.size.width == b.size.width && a.size.height == b.size.height
    }

    static func main() {
        let normal = rect(0, 45, 1024, 699)
        let large = rect(100, 90, 570, 705)
        let normalLimit = WhisperWindowLayout.limit(in: normal)
        let first = WhisperWindowLayout.fit(large, in: normalLimit)
        precondition(contains(normalLimit, first))
        let resized = rect(0, 42, 640, 334)
        let smallLimit = WhisperWindowLayout.limit(in: resized)
        let second = WhisperWindowLayout.fit(first, in: smallLimit)
        precondition(contains(smallLimit, second))
        precondition(second.size.height == smallLimit.size.height)
        let external = rect(-900, -500, 800, 460)
        let externalLimit = WhisperWindowLayout.limit(in: external)
        precondition(contains(externalLimit, WhisperWindowLayout.fit(large, in: externalLimit)))
        let moved = rect(20, 80, 400, 250)
        precondition(same(WhisperWindowLayout.fit(moved, in: normalLimit), moved))
        precondition(same(WhisperWindowLayout.fit(second, in: smallLimit), second))
        print("Whisper Model Manager frame layout tests passed (1024x768, reduced viewport, external display, stable position).")
    }
}
