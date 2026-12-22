import AppKit
import CoreGraphics
import ScreenCaptureKit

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
        alert.informativeText = "Capture the entire display containing the pointer when you clicked Screen Shot, or choose and resize a region on any connected display. The PNG is saved in \(LibraryDestination.screenShotsName) and automatically copied to the clipboard. Press ⌘V to paste into a compatible app."
        let openFolder = NSButton(checkboxWithTitle: "Open destination folder after capture", target: nil, action: nil)
        openFolder.state = ScreenshotOutput.shouldOpenFolder() ? .on : .off
        openFolder.sizeToFit()
        alert.accessoryView = openFolder
        alert.addButton(withTitle: "Full Screen")
        alert.addButton(withTitle: "Selected Region")
        alert.addButton(withTitle: "Exit Capture").keyEquivalent = "\u{1b}"
        let choice = alert.runModal()
        let mode: CaptureMode
        if choice == .alertFirstButtonReturn { mode = .fullScreen }
        else if choice == .alertSecondButtonReturn { mode = .region }
        else { return nil }

        // Commit the checkbox preference only when a capture mode is chosen.
        let openFolderAfterCapture = openFolder.state == .on
        ScreenshotOutput.rememberOpenFolder(openFolderAfterCapture)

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
        guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]),
              !png.isEmpty else { throw CaptureProblem("Could not encode the screenshot as PNG.") }
        let folder = try LibraryDestination.screenShotsFolder(path: destination)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss-SSS"
        let filename = "Screenshot_" + formatter.string(from: Date()) + "_" + UUID().uuidString + ".png"
        let target = folder.appendingPathComponent(filename, isDirectory: false)
        return try ScreenshotOutput.savePNG(png, to: target, openFolderAfterCapture: openFolderAfterCapture) { imageData in
            ScreenshotOutput.copyPNG(imageData, to: .general)
        }
    }
}
