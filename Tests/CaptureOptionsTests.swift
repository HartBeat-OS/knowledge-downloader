import Foundation
import CoreGraphics

@main
struct CaptureOptionsTests {
    // Use the imported struct initializers, not SDK-dependent conveniences.
    static func rect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> CGRect {
        CGRect(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
    }

    static func main() {
        let bounds = rect(x: 0, y: 0, width: 1512, height: 982)
        let region = rect(x: 100, y: 100, width: 640, height: 360)
        var options = CaptureOptions()
        precondition(options.mode == .region && !options.includesCursor && !options.includesMicrophone && options.shouldCrop)
        precondition(options.isValid(region: region, displayBounds: bounds))
        precondition(!options.isValid(region: rect(x: -1, y: 0, width: 640, height: 360), displayBounds: bounds))
        precondition(!options.isValid(region: rect(x: 0, y: 0, width: 1, height: 1), displayBounds: bounds))
        precondition(!options.isValid(region: rect(x: 0, y: 0, width: -640, height: 360), displayBounds: bounds))
        precondition(!options.isValid(region: rect(x: 1500, y: 950, width: 40, height: 40), displayBounds: bounds))
        precondition(!options.isValid(region: rect(x: .infinity, y: 0, width: 640, height: 360), displayBounds: bounds))
        precondition(!options.isValid(region: region, displayBounds: rect(x: 0, y: 0, width: -1512, height: 982)))
        options.includesCursor = true
        options.mode = .fullScreen
        precondition(!options.shouldCrop && options.includesCursor)
        precondition(options.isValid(region: bounds, displayBounds: bounds))
        precondition(!options.isValid(region: region, displayBounds: bounds))
        precondition(!options.isValid(region: bounds, displayBounds: rect(x: 0, y: 0, width: 1920, height: 1080)))
        options.mode = .window
        options.includesMicrophone = true
        precondition(!options.shouldCrop && !options.isValid(region: bounds, displayBounds: bounds))
        options.mode = .region
        precondition(options.includesMicrophone)
        precondition(options.includesCursor && options.shouldCrop)
        precondition(!CaptureOptions().includesCursor && !CaptureOptions().includesMicrophone && CaptureOptions().mode == .region)
        // Screenshots retain native pixel dimensions without the video size cap.
        let retinaRegion = ScreenshotGeometry(mode: .region, region: region, displayBounds: bounds, scale: 2)
        precondition(retinaRegion?.width == 1280 && retinaRegion?.height == 720)
        precondition(retinaRegion?.sourceRect?.origin.x == 100 && retinaRegion?.sourceRect?.origin.y == 100)
        precondition(retinaRegion?.sourceRect?.size.width == 640 && retinaRegion?.sourceRect?.size.height == 360)
        let retinaFull = ScreenshotGeometry(mode: .fullScreen, region: bounds, displayBounds: bounds, scale: 2)
        precondition(retinaFull?.width == 3024 && retinaFull?.height == 1964 && retinaFull?.sourceRect.map { _ in true } == nil)
        let standardRegion = ScreenshotGeometry(mode: .region, region: region, displayBounds: bounds, scale: 1)
        precondition(standardRegion?.width == 640 && standardRegion?.height == 360)
        precondition(ScreenshotGeometry(mode: .region, region: region, displayBounds: bounds, scale: 0) == nil)
        precondition(ScreenshotGeometry(mode: .region, region: region, displayBounds: bounds, scale: .infinity) == nil)
        precondition(ScreenshotGeometry(mode: .region, region: region, displayBounds: bounds, scale: .greatestFiniteMagnitude) == nil)
        precondition(ScreenshotGeometry(mode: .region, region: rect(x: -1, y: 10, width: 640, height: 360), displayBounds: bounds, scale: 2) == nil)
        precondition(ScreenshotGeometry(mode: .fullScreen, region: region, displayBounds: bounds, scale: 2) == nil)
        precondition(ScreenshotGeometry(mode: .window, region: bounds, displayBounds: bounds, scale: 2) == nil)
        print("Screenshot geometry tests passed (Retina, standard, full display, crop, invalid and stale bounds).")
        print("Capture options tests passed (default, bounds, full display, mode switch, cursor and microphone reset, window validation).")
    }
}
