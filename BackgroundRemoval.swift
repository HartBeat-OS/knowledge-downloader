import Foundation

/// The three user-facing strategies share the same full-resolution, local output.
enum BackgroundRemovalMode: String, CaseIterable, Sendable {
    case automatic, graphics, photos

    var title: String {
        switch self {
        case .automatic: return "Automatic (Recommended)"
        case .graphics: return "Logos, Graphics & Illustrations"
        case .photos: return "Photos, People & Objects"
        }
    }

    private static let preferenceKey = "hartbeatScreenshotBackgroundRemovalMode"
    static func restored(from defaults: UserDefaults = .standard) -> Self {
        Self(rawValue: defaults.string(forKey: preferenceKey) ?? "") ?? .automatic
    }
    func remember(in defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.preferenceKey)
    }
}

/// Native CPU pixel operations. All buffers are 8-bit, premultiplied sRGB RGBA,
/// tightly packed in the same orientation. No files, network or model loading.
enum BackgroundMatting {
    // Bound transient memory on Apple Silicon laptops; never silently resize.
    static let maximumPixels = 24_000_000
    static func validSize(width: Int, height: Int) -> Bool {
        width > 0 && height > 0 && width <= maximumPixels / height
    }

    struct RGB: Equatable {
        let r: Int
        let g: Int
        let b: Int
        init(_ bytes: [UInt8], _ pixel: Int) {
            let i = pixel * 4
            r = Int(bytes[i]); g = Int(bytes[i + 1]); b = Int(bytes[i + 2])
        }
        func distance(to other: RGB) -> Int {
            max(abs(r - other.r), max(abs(g - other.g), abs(b - other.b)))
        }
    }

    private static func opaque(_ bytes: [UInt8], _ pixel: Int) -> Bool {
        bytes[pixel * 4 + 3] == 255
    }

    /// A dominant, near-flat perimeter is a prerequisite, not a universal
    /// background detector. Automatic additionally requires a small palette.
    static func flatBackground(_ bytes: [UInt8], width: Int, height: Int,
                               requireGraphicPalette: Bool) -> RGB? {
        guard validSize(width: width, height: height), width >= 5, height >= 5,
              bytes.count == width * height * 4 else { return nil }
        let step = max(1, max(width, height) / 256)
        var border: [RGB] = []
        for x in stride(from: 0, to: width, by: step) {
            for y in [0, height - 1] {
                let p = y * width + x
                guard opaque(bytes, p) else { return nil }
                border.append(RGB(bytes, p))
            }
        }
        for y in stride(from: 0, to: height, by: step) {
            for x in [0, width - 1] {
                let p = y * width + x
                guard opaque(bytes, p) else { return nil }
                border.append(RGB(bytes, p))
            }
        }
        let middle = border.count / 2
        // The median protects against isolated foreground pixels at the edge.
        let bg = RGB([UInt8(border.map(\.r).sorted()[middle]),
                      UInt8(border.map(\.g).sorted()[middle]),
                      UInt8(border.map(\.b).sorted()[middle]), 255], 0)
        guard border.filter({ $0.distance(to: bg) <= 12 }).count * 100 >= border.count * 92 else { return nil }
        if requireGraphicPalette {
            var histogram: [Int: Int] = [:]
            var count = 0
            var nonBackground = 0
            let sx = max(1, width / 128)
            let sy = max(1, height / 128)
            for y in stride(from: 0, to: height, by: sy) {
                for x in stride(from: 0, to: width, by: sx) {
                    let p = y * width + x
                    guard opaque(bytes, p) else { return nil }
                    let c = RGB(bytes, p)
                    if c.distance(to: bg) > 12 { nonBackground += 1 }
                    let bin = (c.r / 16) * 256 + (c.g / 16) * 16 + c.b / 16
                    histogram[bin, default: 0] += 1
                    count += 1
                }
            }
            // Reject near-empty, edge-dominated or highly varied samples.
            guard nonBackground * 100 >= count, nonBackground * 100 <= count * 85,
                  histogram.values.sorted(by: >).prefix(16).reduce(0, +) * 100 >= count * 96 else { return nil }
        }
        return bg
    }

    private static func forNeighbors(_ p: Int, width: Int, height: Int, _ visit: (Int) -> Void) {
        if p % width > 0 { visit(p - 1) }
        if p % width < width - 1 { visit(p + 1) }
        if p >= width { visit(p - width) }
        if p < (height - 1) * width { visit(p + width) }
    }

    /// Estimate the foreground coverage of a mixed pixel from local foreground
    /// and background colors. Reject low contrast or poor color-model fits.
    private static func coverage(source: RGB, foreground: RGB, background: RGB) -> Double? {
        let dr = Double(foreground.r - background.r)
        let dg = Double(foreground.g - background.g)
        let db = Double(foreground.b - background.b)
        let sr = Double(source.r - background.r)
        let sg = Double(source.g - background.g)
        let sb = Double(source.b - background.b)
        let length = dr * dr + dg * dg + db * db
        guard length >= 1600 else { return nil }
        let a = (sr * dr + sg * dg + sb * db) / length
        guard a >= -0.03, a <= 1.03 else { return nil }
        let residual = max(abs(sr - a * dr), max(abs(sg - a * dg), abs(sb - a * db)))
        guard residual <= 7 else { return nil }
        return min(1, max(0, a))
    }

    private static func byte(_ value: Double, limit: Int = 255) -> UInt8 {
        UInt8(max(0, min(limit, Int(value.rounded()))))
    }

    /// Recover a premultiplied edge color from C = alpha * F + (1-alpha) * B.
    private static func writeMixed(_ result: inout [UInt8], pixel: Int,
                                   source: RGB, background: RGB, alpha: Double) {
        let i = pixel * 4
        let a = Int((alpha * 255).rounded())
        result[i] = byte(Double(source.r) - (1 - alpha) * Double(background.r), limit: a)
        result[i + 1] = byte(Double(source.g) - (1 - alpha) * Double(background.g), limit: a)
        result[i + 2] = byte(Double(source.b) - (1 - alpha) * Double(background.b), limit: a)
        result[i + 3] = UInt8(a)
    }

    /// Remove only background pixels connected to the perimeter. In particular,
    /// do NOT globally remove white/gray or fill all holes in an AI mask.
    /// A two-pixel foreground boundary band permits conservative de-matting;
    /// enclosed light fills and interior outlines remain unchanged.
    static func graphics(_ source: [UInt8], width: Int, height: Int,
                         background: RGB) -> [UInt8]? {
        guard validSize(width: width, height: height), source.count == width * height * 4 else { return nil }
        let n = width * height
        // 0 = protected interior, 1 = exterior, 2/3 = foreground edge bands.
        var labels = [UInt8](repeating: 0, count: n)
        var queue = [Int32]()
        queue.reserveCapacity(min(n, 1_000_000))
        func seed(_ p: Int) {
            if labels[p] == 0 && opaque(source, p) && RGB(source, p).distance(to: background) <= 12 {
                labels[p] = 1
                queue.append(Int32(p))
            }
        }
        for x in 0..<width {
            seed(x); seed((height - 1) * width + x)
        }
        for y in 0..<height {
            seed(y * width); seed(y * width + width - 1)
        }
        var cursor = 0
        while cursor < queue.count {
            let p = Int(queue[cursor]); cursor += 1
            forNeighbors(p, width: width, height: height, seed)
        }
        // A flat/blank image and an unconvincing exterior fail without an output.
        guard queue.count >= max(1, n / 100), n - queue.count >= max(1, n / 1000) else { return nil }
        for q in queue {
            forNeighbors(Int(q), width: width, height: height) { p in
                if labels[p] == 0 { labels[p] = 2 }
            }
        }
        queue.removeAll(keepingCapacity: false)
        for p in 0..<n where labels[p] == 2 {
            forNeighbors(p, width: width, height: height) { q in
                if labels[q] == 0 { labels[q] = 3 }
            }
        }
        var result = source
        for p in 0..<n {
            let i = p * 4
            if labels[p] == 1 {
                result[i] = 0; result[i + 1] = 0; result[i + 2] = 0; result[i + 3] = 0
                continue
            }
            guard labels[p] >= 2, opaque(source, p) else { continue }
            let color = RGB(source, p)
            // Choose the closest protected color that plausibly explains the
            // pixel as a mixture. Do not modify crisp edges or interior fills.
            let x = p % width, y = p / width
            var bestDistance = 25
            var bestAlpha: Double?
            for yy in max(0, y - 4)...min(height - 1, y + 4) {
                for xx in max(0, x - 4)...min(width - 1, x + 4) {
                    let q = yy * width + xx
                    let d = (xx - x) * (xx - x) + (yy - y) * (yy - y)
                    guard d < bestDistance, labels[q] == 0, opaque(source, q) else { continue }
                    let fg = RGB(source, q)
                    guard fg.distance(to: background) >= color.distance(to: background) + 14,
                          let alpha = coverage(source: color, foreground: fg, background: background),
                          alpha > 0.05, alpha < 0.94 else { continue }
                    bestDistance = d; bestAlpha = alpha
                }
            }
            if let alpha = bestAlpha {
                writeMixed(&result, pixel: p, source: color, background: background, alpha: alpha)
            }
        }
        return result
    }

    /// Refine Vision's full-resolution alpha at uncertain boundaries, using
    /// nearby confident foreground/background samples from the original image.
    /// Hard mask interiors are not blurred, extrapolated, or filled globally.
    static func photos(_ source: [UInt8], masked: [UInt8], width: Int, height: Int) -> [UInt8]? {
        guard validSize(width: width, height: height),
              source.count == width * height * 4, masked.count == source.count else { return nil }
        let n = width * height
        var result = masked
        for p in 0..<n {
            let a = Int(masked[p * 4 + 3])
            guard opaque(source, p) else { continue }
            if a <= 8 || a >= 247 {
                var opposite = false
                forNeighbors(p, width: width, height: height) { q in
                    let qa = Int(masked[q * 4 + 3])
                    if abs(qa - a) >= 96 { opposite = true }
                }
                guard opposite else { continue }
            }
            let x = p % width, y = p / width
            var fg: RGB?, bg: RGB?
            var fd = 26, bd = 26
            for yy in max(0, y - 4)...min(height - 1, y + 4) {
                for xx in max(0, x - 4)...min(width - 1, x + 4) {
                    let q = yy * width + xx
                    guard q != p, opaque(source, q) else { continue }
                    let d = (xx - x) * (xx - x) + (yy - y) * (yy - y)
                    let qa = masked[q * 4 + 3]
                    if qa >= 250 && d < fd { fg = RGB(source, q); fd = d }
                    if qa <= 5 && d < bd { bg = RGB(source, q); bd = d }
                }
            }
            let color = RGB(source, p)
            guard let fg, let bg,
                  let estimated = coverage(source: color, foreground: fg, background: bg) else { continue }
            // Bound departures from segmentation; the original model remains
            // authoritative for ambiguous or complex colors.
            let originalAlpha = Double(a) / 255
            guard abs(estimated - originalAlpha) <= 0.40 else { continue }
            writeMixed(&result, pixel: p, source: color, background: bg, alpha: estimated)
        }
        return result
    }
}
