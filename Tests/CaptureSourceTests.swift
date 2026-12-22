import Foundation

@main
struct CaptureSourceTests {
    static func main() {
        func check(_ label: String, _ reference: String, _ expectedName: String,
                   _ expectedPlatform: String, _ expectedAttribution: String) {
            let value = CaptureSource.resolve(label: label, reference: reference)
            precondition(value.name == expectedName && value.platform == expectedPlatform &&
                         value.attribution == expectedAttribution, "Unexpected provenance for " + label)
        }
        check("Google Cloud Webinar", "", "Google Cloud Webinar", "Screen Capture", "user_entered")
        check("Webinar Replay", "https://example.com/replay", "Webinar Replay", "Screen Capture", "user_entered")
        check("", "https://example.com/replay", "example.com", "Screen Capture", "url_host_detected")
        check("", "https://substack.com/@author/note/c-123", "Substack", "Substack", "url_host_detected")
        check("Google ADK Course", "https://www.youtube.com/watch?v=aa", "Google ADK Course", "YouTube", "user_entered")
        check("substack", "", "Substack", "Substack", "user_selected")
        check("", "", "Unspecified", "Screen Capture", "unspecified")
        check("Design / Research", "", "Design / Research", "Screen Capture", "user_entered")
        check("", "https://youtube.com.example.org/watch", "youtube.com.example.org", "Screen Capture", "url_host_detected")
        precondition(CaptureSource.validReference("http://example.com/webinar"))
        precondition(CaptureSource.validReference(""))
        precondition(!CaptureSource.validReference("file:///tmp/video"))
        precondition(!CaptureSource.validReference("https://user:secret@example.com"))
        precondition(!CaptureSource.validReference("https://example.com\n"))
        precondition(!CaptureSource.validLabel("Bad\nName"))
        precondition(!CaptureSource.validLabel(String(repeating: "a", count: 161)))
        precondition(CaptureSource.suggestions.last == "Other")
        precondition(!CaptureSource.suggestions.contains("Local Video"))
        check("Other", "", "Other", "Screen Capture", "user_entered")
        check("Local Video", "", "Local Video", "Screen Capture", "user_entered")
        print("Capture source attribution and suggestions tests passed.")
    }
}
