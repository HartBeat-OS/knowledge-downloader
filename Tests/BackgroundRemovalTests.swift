import CoreGraphics
import Foundation
import ImageIO

@main
struct BackgroundRemovalTests {
    static func main() throws {
        let suite = "com.hartbeatos.background-tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        precondition(BackgroundRemovalMode.restored(from: defaults) == .graphics)
        precondition(BackgroundRemovalMode.allCases == [.graphics, .photos])
        defaults.set("automatic", forKey: "hartbeatScreenshotBackgroundRemovalMode")
        precondition(BackgroundRemovalMode.restored(from: defaults) == .graphics)
        for mode in BackgroundRemovalMode.allCases {
            mode.remember(in: defaults)
            precondition(BackgroundRemovalMode.restored(from: defaults) == mode)
        }
        defaults.set("invalid", forKey: "hartbeatScreenshotBackgroundRemovalMode")
        precondition(BackgroundRemovalMode.restored(from: defaults) == .graphics)
        precondition(!BackgroundMatting.validSize(width: Int.max, height: 2))
        precondition(!BackgroundMatting.validSize(width: 0, height: 2))
        precondition(!BackgroundMatting.validSize(width: 6000, height: 5000))
        precondition(BackgroundMatting.validSize(width: 6000, height: 4000))

        let w = 48, h = 36
        let bg: [UInt8] = [236, 236, 236, 255]
        let outline: [UInt8] = [36, 56, 76, 255]
        let fill: [UInt8] = [232, 232, 232, 255] // almost identical to background
        let blend: [UInt8] = [136, 146, 156, 255] // 50% contour coverage
        var original = Array(repeating: bg, count: w * h).flatMap { $0 }
        func pixel(_ bytes: [UInt8], _ x: Int, _ y: Int) -> [UInt8] {
            let i = (y * w + x) * 4
            return Array(bytes[i..<(i + 4)])
        }
        func put(_ bytes: inout [UInt8], _ x: Int, _ y: Int, _ rgba: [UInt8]) {
            let i = (y * w + x) * 4
            bytes.replaceSubrange(i..<(i + 4), with: rgba)
        }
        // Closed light-filled graphic with an anti-aliased outer border and
        // open notch in the right side (background connected to perimeter).
        for y in 6...29 {
            for x in 8...37 {
                put(&original, x, y, outline)
            }
        }
        for y in 12...23 {
            for x in 14...25 { put(&original, x, y, fill) }
        }
        for y in 14...20 {
            for x in 31...37 { put(&original, x, y, bg) }
        }
        for y in 9...26 { put(&original, 7, y, blend) }
        // Separate colored lettering must survive alongside the main icon.
        let red: [UInt8] = [218, 30, 35, 255]
        let gold: [UInt8] = [223, 180, 32, 255]
        for y in 9...13 {
            for x in 40...41 { put(&original, x, y, red) }
            for x in 44...45 { put(&original, x, y, gold) }
        }
        let estimate = BackgroundMatting.flatBackground(original, width: w, height: h)!
        let result = BackgroundMatting.graphics(original, width: w, height: h, background: estimate)!
        precondition(result.count == original.count)
        precondition(pixel(result, 0, 0) == [0, 0, 0, 0])
        precondition(pixel(result, 35, 17) == [0, 0, 0, 0])
        precondition(pixel(result, 20, 17) == fill)
        precondition(pixel(result, 14, 12) == fill)
        precondition(pixel(result, 8, 18) == outline)
        precondition(pixel(result, 40, 11) == red)
        precondition(pixel(result, 44, 11) == gold)
        precondition(pixel(result, 43, 11) == [0, 0, 0, 0])
        let edge = pixel(result, 7, 18)
        precondition(abs(Int(edge[3]) - 128) <= 1)
        precondition(abs(Int(edge[0]) - 18) <= 1 && abs(Int(edge[1]) - 28) <= 1 && abs(Int(edge[2]) - 38) <= 1)
        let blank = Array(repeating: bg, count: w * h).flatMap { $0 }
        precondition(BackgroundMatting.graphics(blank, width: w, height: h, background: estimate) == nil)
        var varied = original
        for y in 0..<h {
            put(&varied, 0, y, [0, 90, 200, 255])
            put(&varied, w - 1, y, [230, 0, 90, 255])
        }
        precondition(BackgroundMatting.flatBackground(varied, width: w, height: h) == nil)
        precondition(BackgroundMatting.graphics([], width: w, height: h, background: estimate) == nil)

        // A synthetic Vision-like edge: a 50% pixel with contaminated color.
        var photo = blank
        var mask = [UInt8](repeating: 0, count: photo.count)
        for y in 0..<h {
            for x in 20..<w {
                put(&photo, x, y, outline)
                put(&mask, x, y, outline)
            }
            put(&photo, 19, y, blend)
            put(&mask, 19, y, [68, 73, 78, 128])
        }
        let refined = BackgroundMatting.photos(photo, masked: mask, width: w, height: h)!
        precondition(pixel(refined, 19, 18) == edge)
        precondition(pixel(refined, 0, 18) == [0, 0, 0, 0])
        precondition(pixel(refined, 30, 18) == outline)
        precondition(BackgroundMatting.photos(photo, masked: [], width: w, height: h) == nil)

        if #available(macOS 14.0, *) {
            let provider = CGDataProvider(data: Data(original) as CFData)!
            let image = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32,
                                bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue |
                                                         CGBitmapInfo.byteOrder32Big.rawValue),
                                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
            let png = try ScreenshotImageCodec.encode(image)
            let graphics = try ScreenshotImageCodec.removeBackground(fromPNG: png, mode: .graphics)
            let defaultGraphics = try ScreenshotImageCodec.removeBackground(fromPNG: png)
            precondition(graphics == defaultGraphics)
            let decoded = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(graphics as CFData, nil)!, 0, nil)!
            precondition(decoded.width == w && decoded.height == h)
            precondition(ScreenshotImageCodec.hasUsableTransparency(decoded))
        }
        print("Intelligent Background Removal tests passed (two modes, obsolete preference migration, disconnected lettering, size bounds, flat graphic selection, protected light fill, open notch, crisp and matted edges, blank/varied rejection, photo alpha refinement, native PNG dimensions and default graphics routing).")
    }
}
