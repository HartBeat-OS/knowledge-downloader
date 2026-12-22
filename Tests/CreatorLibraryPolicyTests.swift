import Foundation

@main
struct CreatorLibraryPolicyTests {
    static func main() {
        precondition(CreatorPolicy.youtubeURL("https://www.youtube.com/@Creator")?.absoluteString == "https://www.youtube.com/@Creator/videos")
        precondition(CreatorPolicy.youtubeURL("https://youtube.com/playlist?list=PLabcdefghijk&foo=bar")?.absoluteString == "https://www.youtube.com/playlist?list=PLabcdefghijk")
        for bad in ["http://youtube.com/@a", "https://youtube.com.evil.test/@a", "https://u:p@youtube.com/@a", "https://youtube.com/watch?v=abcdefghijk", "https://youtube.com:123/@a", "https://youtube.com/@a/shorts"] {
            precondition(CreatorPolicy.youtubeURL(bad) == nil, bad)
        }
        precondition(CreatorPolicy.date("20260230") == nil)
        precondition(CreatorPolicy.date("20261221") == "2026-12-21")
        precondition(CreatorPolicy.validVideoID("abcdefghijk"))
        precondition(!CreatorPolicy.validVideoID("../bad"))
        let a = CreatorItem(id: "a", title: "A", source: "a", date: "2026-12-20", duration: nil, position: 0, local: false)
        let b = CreatorItem(id: "b", title: "B", source: "b", date: "2026-12-21", duration: nil, position: 2, local: false)
        let c = CreatorItem(id: "c", title: "C", source: "c", date: nil, duration: nil, position: 1, local: false)
        precondition(CreatorPolicy.sorted([a,c,b,b], order: .newest).map(\.id) == ["b","a","c"])
        precondition(CreatorPolicy.sorted([a,c,b,b], order: .oldest).map(\.id) == ["a","b","c"])
        precondition(CreatorScope.ten.limit == 10 && CreatorScope.all.limit == 100)
        print("Creator Library policy tests passed (URL allowlist, date validation, ordering, deduplication, bounded scope).")
    }
}
