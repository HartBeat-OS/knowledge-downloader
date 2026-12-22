import Foundation

@main
struct CreatorLibraryPolicyTests {
    static func main() {
        precondition(CreatorPolicy.youtubeURL("https://www.youtube.com/@Creator")?.absoluteString == "https://www.youtube.com/@Creator/videos")
        precondition(CreatorPolicy.youtubeURL("https://youtube.com/playlist?list=PLabcdefghijk&foo=bar")?.absoluteString == "https://www.youtube.com/playlist?list=PLabcdefghijk")
        for bad in ["http://youtube.com/@a", "https://youtube.com.evil.test/@a", "https://u:p@youtube.com/@a", "https://youtube.com/watch?v=abcdefghijk", "https://youtube.com:123/@a", "https://youtube.com/@a/shorts"] {
            precondition(CreatorPolicy.youtubeURL(bad) == nil, bad)
        }
        let tiktok = CreatorPolicy.tiktokURL("https://www.tiktok.com/@restructureai")!
        precondition(tiktok.absoluteString == "https://www.tiktok.com/@restructureai")
        precondition(CreatorPolicy.tiktokURL("@restructureai") == tiktok)
        precondition(CreatorPolicy.tiktokURL("https://tiktok.com/@restructureai/?foo=bar") == tiktok)
        precondition(CreatorPolicy.detectPlatform(tiktok.absoluteString) == .tiktok)
        precondition(CreatorPolicy.detectPlatform("https://youtube.com/@a") == .youtube)
        precondition(CreatorPolicy.detectPlatform("@a") == nil)
        precondition(!CreatorPlatform.instagram.supported && CreatorPlatform.local.supported)
        for bad in ["http://tiktok.com/@a", "https://tiktok.com.evil.test/@a", "https://u:p@tiktok.com/@a", "https://tiktok.com:123/@a", "https://tiktok.com/@a/video/1234567890123456789", "@a/b", "https://tiktok.com/tag/ai"] {
            precondition(CreatorPolicy.tiktokURL(bad) == nil, bad)
        }
        let id = "1234567890123456789"
        let video = CreatorPolicy.tiktokVideoURL(profile: tiktok, id: id)!
        precondition(video == tiktok.absoluteString + "/video/" + id)
        precondition(CreatorPolicy.tiktokVideoURL(profile: tiktok, id: "../wrong") == nil)
        let valid = CreatorItem(id: id, title: "Sample", source: video, date: nil, duration: nil, position: 0, local: false)
        precondition(CreatorPolicy.checkedRemoteItem(valid) == .tiktok)
        let bad = CreatorItem(id: "1234567890000000000", title: "Sample", source: video, date: nil, duration: nil, position: 0, local: false)
        precondition(CreatorPolicy.checkedRemoteItem(bad) == nil)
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
        let times = (0..<12).map { n in
            CreatorItem(id: String(n), title: "Sample", source: "", date: "2026-12-21", duration: nil, position: 12-n, local: false, timestamp: Double(n+1))
        }
        precondition(CreatorPolicy.selection(times, order: .oldest, scope: .ten).map(\.id) == (0..<10).map { String($0) })
        precondition(CreatorPolicy.selection(times, order: .newest, scope: .ten).map(\.id) == (2..<12).reversed().map { String($0) })
        print("Creator Library policy tests passed (YouTube/TikTok URL allowlists, platform detection, URL identity, date validation, timestamp ordering, deduplication, bounded scope).")
    }
}
