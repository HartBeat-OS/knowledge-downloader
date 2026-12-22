import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

enum ScreenshotImageError: LocalizedError {
    case noFormat
    case cannotEncode(String)
    case noForeground
    case invalidMask
    case unsupportedGraphicsBackground
    case imageTooLarge
    case allOutputsFailed([String])

    var errorDescription: String? {
        switch self {
        case .noFormat: return "Select at least one image format."
        case .cannotEncode(let format): return "Could not encode the \(format) image."
        case .noForeground: return "No distinct foreground was detected."
        case .invalidMask: return "Background removal did not produce a useful transparent image."
        case .unsupportedGraphicsBackground: return "Graphics mode needs a distinct subject on a nearly uniform background. Try Photos, People & Objects or select a tighter region."
        case .imageTooLarge: return "Background removal supports up to 24 million pixels. Select a smaller region; ordinary PNG/JPG capture is unaffected."
        case .allOutputsFailed(let failures): return "No image saved. " + failures.joined(separator: " ")
        }
    }
}

enum ScreenshotImageCodec {
    static func encode(_ image: CGImage, jpeg: Bool = false) throws -> Data {
        let data = NSMutableData()
        let type = jpeg ? UTType.jpeg.identifier : UTType.png.identifier
        let label = jpeg ? "JPG" : "PNG"
        guard let destination = CGImageDestinationCreateWithData(data, type as CFString, 1, nil) else {
            throw ScreenshotImageError.cannotEncode(label)
        }
        let properties = jpeg ? [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary : nil
        CGImageDestinationAddImage(destination, image, properties)
        guard CGImageDestinationFinalize(destination), data.length > 0 else {
            throw ScreenshotImageError.cannotEncode(label)
        }
        return data as Data
    }

    // A bounded alpha check rejects completely blank or opaque masks.
    // Rendering to a small RGBA image avoids allocating a second full-size bitmap.
    static func hasUsableTransparency(_ image: CGImage) -> Bool {
        switch image.alphaInfo {
        case .premultipliedLast, .premultipliedFirst, .last, .first: break
        default: return false
        }
        let scale = min(1.0, 256.0 / Double(max(image.width, image.height)))
        let width = max(1, Int((Double(image.width) * scale).rounded(.up)))
        let height = max(1, Int((Double(image.height) * scale).rounded(.up)))
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        return bytes.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height,
                                          bitsPerComponent: 8, bytesPerRow: width * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue |
                                            CGBitmapInfo.byteOrder32Big.rawValue) else { return false }
            context.interpolationQuality = .low
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            var foreground = false
            var background = false
            for i in stride(from: 3, to: buffer.count, by: 4) {
                foreground = foreground || buffer[i] > 0
                background = background || buffer[i] < 255
                if foreground && background { return true }
            }
            return false
        }
    }

    static func encodeTransparent(_ image: CGImage, width: Int, height: Int) throws -> Data {
        guard image.width == width, image.height == height, hasUsableTransparency(image) else {
            throw ScreenshotImageError.invalidMask
        }
        return try encode(image)
    }

    // Convert both original and Vision result to the same sRGB bitmap layout.
    private static func rgba(_ image: CGImage) throws -> [UInt8] {
        guard BackgroundMatting.validSize(width: image.width, height: image.height),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw ScreenshotImageError.imageTooLarge
        }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let rendered = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: image.width, height: image.height,
                                          bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                          space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue |
                                            CGBitmapInfo.byteOrder32Big.rawValue) else { return false }
            context.setBlendMode(.copy)
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard rendered else { throw ScreenshotImageError.invalidMask }
        return bytes
    }

    private static func image(from bytes: [UInt8], width: Int, height: Int) throws -> CGImage {
        guard let provider = CGDataProvider(data: Data(bytes) as CFData),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: colorSpace,
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue |
                                                           CGBitmapInfo.byteOrder32Big.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else {
            throw ScreenshotImageError.invalidMask
        }
        return image
    }

    /// Local, full-canvas processing. Graphics uses perimeter-connected
    /// background removal; photos use Apple's foreground model and local matting.
    /// Automatic tries graphics only with conservative palette/border evidence.
    @available(macOS 14.0, *)
    static func removeBackground(fromPNG png: Data, mode: BackgroundRemovalMode = .automatic) throws -> Data {
        guard let source = CGImageSourceCreateWithData(png as CFData, nil),
              let original = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw ScreenshotImageError.cannotEncode("source PNG")
        }
        let width = original.width, height = original.height
        guard BackgroundMatting.validSize(width: width, height: height) else {
            throw ScreenshotImageError.imageTooLarge
        }
        let pixels = try rgba(original)
        if mode != .photos,
           let background = BackgroundMatting.flatBackground(pixels, width: width, height: height,
                                                             requireGraphicPalette: mode == .automatic),
           let cutout = BackgroundMatting.graphics(pixels, width: width, height: height, background: background),
           let encoded = try? encodeTransparent(image(from: cutout, width: width, height: height),
                                                width: width, height: height) {
            return encoded
        }
        if mode == .graphics { throw ScreenshotImageError.unsupportedGraphicsBackground }

        // Vision is supplied by macOS; no external model or API is used.
        let handler = VNImageRequestHandler(cgImage: original, options: [:])
        let request = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([request])
        guard let observation = request.results?.first, !observation.allInstances.isEmpty else {
            throw ScreenshotImageError.noForeground
        }
        let buffer = try observation.generateMaskedImage(ofInstances: observation.allInstances,
                                                         from: handler, croppedToInstancesExtent: false)
        let masked = CIImage(cvPixelBuffer: buffer)
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let visionImage = CIContext().createCGImage(masked, from: masked.extent, format: .RGBA8,
                                                          colorSpace: colorSpace),
              visionImage.width == width, visionImage.height == height,
              hasUsableTransparency(visionImage) else { throw ScreenshotImageError.invalidMask }
        guard let refined = BackgroundMatting.photos(pixels, masked: try rgba(visionImage), width: width, height: height) else {
            throw ScreenshotImageError.invalidMask
        }
        return try encodeTransparent(image(from: refined, width: width, height: height), width: width, height: height)
    }
}
