import AppKit
import ImageIO

@main
@MainActor
struct InvitationArtworkTests {
    static func main() {
        guard CommandLine.arguments.count == 2 else {
            fatalError("Pass the bundled resource directory")
        }
        let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let artwork: [(String, Int, Int)] = [
            ("HartBeatOS-CrowdBuild-Invitation.jpg", 1774, 887),
            ("HartBeatOS-Genie.webp", 600, 900),
            ("HartBeatOS-Maestro.webp", 1672, 941),
            ("HartBeatOS-Beats-Army.webp", 800, 400),
            ("HartBeatOS-In-Action.webp", 1684, 934)
        ]
        for (name, width, height) in artwork {
            let url = directory.appendingPathComponent(name)
            guard NSImage(contentsOf: url) != nil,
                  let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let decoded = CGImageSourceCreateImageAtIndex(source, 0, nil),
                  decoded.width == width, decoded.height == height else {
                fatalError("Cannot decode bundled artwork at its original dimensions: \(name)")
            }
            print("Verified native artwork decode: \(name) \(width)x\(height)")
        }
    }
}
