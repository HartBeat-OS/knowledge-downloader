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
    case allOutputsFailed([String])

    var errorDescription: String? {
        switch self {
        case .noFormat: return "Select at least one image format."
        case .cannotEncode(let format): return "Could not encode the \(format) image."
        case .noForeground: return "No distinct foreground was detected."
        case .invalidMask: return "Background removal did not produce a useful transparent image."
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

    /// Use the operating system's on-device Vision foreground segmentation.
    /// Preserve the full original canvas; never crop to an inferred subject.
    @available(macOS 14.0, *)
    static func removeBackground(fromPNG png: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(png as CFData, nil),
              let original = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw ScreenshotImageError.cannotEncode("source PNG")
        }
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
              let image = CIContext().createCGImage(masked, from: masked.extent, format: .RGBA8,
                                                    colorSpace: colorSpace) else {
            throw ScreenshotImageError.invalidMask
        }
        return try encodeTransparent(image, width: original.width, height: original.height)
    }
}
