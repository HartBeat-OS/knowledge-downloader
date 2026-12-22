import AppKit
import CoreGraphics
import ScreenCaptureKit

/// AppKit target retained for the life of the modal dialog.
@MainActor
private final class BackgroundRemovalControls: NSObject {
    let popup: NSPopUpButton
    init(popup: NSPopUpButton) { self.popup = popup }
    @objc func changed(_ sender: NSButton) {
        popup.isEnabled = sender.state == .on
    }
}

/// A deliberate still image of one display or a selected region of one display.
/// Never opens a microphone or starts a recording. Copies the saved PNG to the clipboard.
@available(macOS 15.0, *)
@MainActor
enum StillCapture {
    static func capture(destination: String) async throws -> ScreenshotOutput.Result? {
        let previousWindow = NSApp.keyWindow ?? NSApp.mainWindow
        let mouse = NSEvent.mouseLocation
        let preferredScreen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ??
            previousWindow?.screen ?? NSScreen.main
        let preferredDisplayID = preferredScreen?.displayID

        let alert = NSAlert()
        alert.messageText = "Screen Shot"
        let explanation = "Capture the entire display containing the pointer when you clicked Screen Shot, or choose and resize a region on any connected display. Save to \(LibraryDestination.screenShotsName); the original image is copied to the clipboard."
        alert.informativeText = explanation
        let formats = ScreenshotOutput.restoredFormats()
        let pngOption = NSButton(checkboxWithTitle: "PNG — Original Quality", target: nil, action: nil)
        let jpgOption = NSButton(checkboxWithTitle: "JPG — Compressed Image", target: nil, action: nil)
        let transparentOption = NSButton(checkboxWithTitle: "Intelligent Background Removal — Transparent PNG", target: nil, action: nil)
        let openFolder = NSButton(checkboxWithTitle: "Open destination folder after capture", target: nil, action: nil)
        pngOption.state = formats.contains(.png) ? .on : .off
        jpgOption.state = formats.contains(.jpg) ? .on : .off
        transparentOption.state = formats.contains(.transparent) ? .on : .off
        openFolder.state = ScreenshotOutput.shouldOpenFolder() ? .on : .off
        let options = [pngOption, jpgOption, transparentOption, openFolder]
        for option in options { option.sizeToFit() }
        let width = max(360, options.map { $0.frame.width }.max() ?? 360)
        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 151))
        let processingMode = NSPopUpButton(frame: NSRect(x: 22, y: 38, width: width - 22, height: 28), pullsDown: false)
        processingMode.addItems(withTitles: BackgroundRemovalMode.allCases.map(\.title))
        processingMode.selectItem(at: BackgroundRemovalMode.allCases.firstIndex(of: .restored()) ?? 0)
        processingMode.setAccessibilityLabel("Background removal processing mode")
        processingMode.toolTip = "Automatic detects flat graphics; Photos uses local Vision. No images leave your Mac."
        let controls = BackgroundRemovalControls(popup: processingMode)
        transparentOption.target = controls
        transparentOption.action = #selector(BackgroundRemovalControls.changed(_:))
        controls.changed(transparentOption)
        defer { withExtendedLifetime(controls) {} }
        for (option, y) in zip(options, [126, 99, 72, 4]) {
            option.frame = NSRect(x: 0, y: CGFloat(y), width: width, height: 24)
            accessory.addSubview(option)
        }
        accessory.addSubview(processingMode)
        alert.accessoryView = accessory
        alert.addButton(withTitle: "Full Screen")
        alert.addButton(withTitle: "Selected Region")
        alert.addButton(withTitle: "Exit Capture").keyEquivalent = "\u{1b}"
        var mode = CaptureMode.region
        var selectedFormats: Set<ScreenshotOutput.Format> = []
        while true {
            let choice = alert.runModal()
            if choice != .alertFirstButtonReturn && choice != .alertSecondButtonReturn { return nil }
            selectedFormats = []
            if pngOption.state == .on { selectedFormats.insert(.png) }
            if jpgOption.state == .on { selectedFormats.insert(.jpg) }
            if transparentOption.state == .on { selectedFormats.insert(.transparent) }
            guard !selectedFormats.isEmpty else {
                alert.informativeText = explanation + "\n\nSelect at least one image format."
                continue
            }
            mode = choice == .alertFirstButtonReturn ? .fullScreen : .region
            break
        }

        // Commit preferences only after choosing a valid capture mode.
        let openFolderAfterCapture = openFolder.state == .on
        ScreenshotOutput.rememberOpenFolder(openFolderAfterCapture)
        ScreenshotOutput.rememberFormats(selectedFormats)
        let modeIndex = processingMode.indexOfSelectedItem
        let modes = BackgroundRemovalMode.allCases
        let backgroundMode = modes.indices.contains(modeIndex) ? modes[modeIndex] : .automatic
        if selectedFormats.contains(.transparent) { backgroundMode.remember() }

        guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
            throw CaptureProblem("Allow Screen & System Audio Recording in System Settings, reopen HartBeat OS Knowledge Harvester if requested, and click Screen Shot again.")
        }

        // Restore the main window on cancel, failure, or successful capture.
        // The region overlay needs the app active, so only order out the main
        // window until the user has explicitly accepted the selected area.
        previousWindow?.orderOut(nil)
        defer {
            NSApp.unhide(nil)
            NSApp.activate(ignoringOtherApps: true)
            previousWindow?.makeKeyAndOrderFront(nil)
        }

        let region: ScreenRegion
        if mode == .region {
            let editor = RegionEditor()
            let result: RegionEditor.Result = await withCheckedContinuation { continuation in
                editor.begin(initial: nil, forScreenshot: true) { choice in
                    continuation.resume(returning: choice)
                }
            }
            // Keep the picker alive across the suspension (its views use weak callbacks).
            withExtendedLifetime(editor) {}
            switch result {
            case .cancel: return nil
            case .record(let selection):
                guard selection.options.mode == .region else {
                    throw CaptureProblem("Invalid screenshot region. Choose the area again.")
                }
                region = selection.region
            }
        } else {
            guard let displayID = preferredDisplayID,
                  let screen = NSScreen.withDisplayID(displayID) else {
                throw CaptureProblem("The selected display is no longer available.")
            }
            region = ScreenRegion(displayID: displayID,
                                  rect: CGRect(origin: .zero, size: screen.frame.size))
        }

        guard let selectedScreen = NSScreen.withDisplayID(region.displayID),
              let geometry = ScreenshotGeometry(
                mode: mode, region: region.rect,
                displayBounds: CGRect(origin: .zero, size: selectedScreen.frame.size),
                scale: selectedScreen.backingScaleFactor) else {
            throw CaptureProblem("The screenshot area is no longer valid. Select it again.")
        }
        let expectedFrame = selectedScreen.frame
        let expectedScale = selectedScreen.backingScaleFactor

        NSApp.hide(nil)
        try await Task.sleep(nanoseconds: 350_000_000)
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let liveScreen = NSScreen.withDisplayID(region.displayID),
              liveScreen.frame == expectedFrame, liveScreen.backingScaleFactor == expectedScale,
              let display = content.displays.first(where: { $0.displayID == region.displayID }) else {
            throw CaptureProblem("The selected display changed before capture. Choose it again.")
        }
        let own = content.applications.filter { $0.processID == ProcessInfo.processInfo.processIdentifier }
        let filter = SCContentFilter(display: display, excludingApplications: own, exceptingWindows: [])
        let config = SCStreamConfiguration()
        config.width = geometry.width
        config.height = geometry.height
        if let sourceRect = geometry.sourceRect { config.sourceRect = sourceRect }
        config.showsCursor = false
        config.capturesAudio = false
        config.captureMicrophone = false
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        guard image.width == geometry.width, image.height == geometry.height else {
            throw CaptureProblem("The screenshot dimensions did not match the selected area. Nothing saved.")
        }
        let png = try ScreenshotImageCodec.encode(image)
        let folder = try LibraryDestination.screenShotsFolder(path: destination)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss-SSS"
        let stem = "Screenshot_" + formatter.string(from: Date()) + "_" + UUID().uuidString
        return try await ScreenshotOutput.saveOutputs(originalPNG: png, in: folder, stem: stem,
                                                      formats: selectedFormats, openFolderAfterCapture: openFolderAfterCapture,
                                                      encodeJPG: { try ScreenshotImageCodec.encode(image, jpeg: true) },
                                                      encodeTransparent: {
            // Pass only owned PNG data across the task boundary; Vision is optional and on-device.
            try await Task.detached(priority: .userInitiated) {
                try ScreenshotImageCodec.removeBackground(fromPNG: png, mode: backgroundMode)
            }.value
        }, copy: { imageData in
            ScreenshotOutput.copyPNG(imageData, to: .general)
        })
    }
}
