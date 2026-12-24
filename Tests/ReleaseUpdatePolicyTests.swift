import Foundation

@main
struct ReleaseUpdatePolicyTests {
    static func main() {
        let stable = InstalledRelease(version: "1.8.0", build: "10817", candidate: "")
        let rc = InstalledRelease(version: "1.8.0", build: "10817", candidate: "RC17")
        func payload(_ tag: String, draft: Bool = false, prerelease: Bool = false) -> Data {
            try! JSONSerialization.data(withJSONObject: ["tag_name": tag, "draft": draft, "prerelease": prerelease, "html_url": "https://untrusted.invalid/"])
        }
        func check(_ expected: ReleaseCheckResult, _ code: Int, _ data: Data, _ installed: InstalledRelease) {
            precondition(ReleaseUpdatePolicy.evaluate(status: code, data: data, installed: installed) == expected)
        }
        let rc30 = InstalledRelease(version: "1.8.1", build: "10848", candidate: "RC30")
        let final181 = InstalledRelease(version: "1.8.1", build: "10849", candidate: "")
        check(.available("v1.8.1"), 200, payload("v1.8.1"), rc30)
        check(.current("v1.8.1"), 200, payload("v1.8.1"), final181)
        let rc182 = InstalledRelease(version: "1.8.2", build: "10850", candidate: "RC1")
        check(.newer("v1.8.1"), 200, payload("v1.8.1"), rc182)
        check(.available("v1.8.2"), 200, payload("v1.8.2"), rc182)
        let rc182second = InstalledRelease(version: "1.8.2", build: "10851", candidate: "RC2")
        check(.newer("v1.8.1"), 200, payload("v1.8.1"), rc182second)
        check(.available("v1.8.2"), 200, payload("v1.8.2"), rc182second)
        let rc182third = InstalledRelease(version: "1.8.2", build: "10852", candidate: "RC3")
        check(.newer("v1.8.1"), 200, payload("v1.8.1"), rc182third)
        check(.available("v1.8.2"), 200, payload("v1.8.2"), rc182third)
        let final182 = InstalledRelease(version: "1.8.2", build: "10853", candidate: "")
        check(.current("v1.8.2"), 200, payload("v1.8.2"), final182)
        check(.available("v1.8.2"), 200, payload("v1.8.2"), final181)
        let rc183 = InstalledRelease(version: "1.8.3", build: "10854", candidate: "RC1")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183)
        let rc183second = InstalledRelease(version: "1.8.3", build: "10855", candidate: "RC2")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183second)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183second)
        let rc183third = InstalledRelease(version: "1.8.3", build: "10856", candidate: "RC3")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183third)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183third)
        let rc183fourth = InstalledRelease(version: "1.8.3", build: "10857", candidate: "RC4")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183fourth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183fourth)
        let rc183fifth = InstalledRelease(version: "1.8.3", build: "10858", candidate: "RC5")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183fifth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183fifth)
        let rc183sixth = InstalledRelease(version: "1.8.3", build: "10859", candidate: "RC6")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183sixth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183sixth)
        let rc183seventh = InstalledRelease(version: "1.8.3", build: "10860", candidate: "RC7")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183seventh)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183seventh)
        let rc183eighth = InstalledRelease(version: "1.8.3", build: "10861", candidate: "RC8")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183eighth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183eighth)
        let rc183ninth = InstalledRelease(version: "1.8.3", build: "10862", candidate: "RC9")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183ninth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183ninth)
        let rc183tenth = InstalledRelease(version: "1.8.3", build: "10863", candidate: "RC10")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183tenth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183tenth)
        let rc183eleventh = InstalledRelease(version: "1.8.3", build: "10864", candidate: "RC11")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183eleventh)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183eleventh)
        let rc183twelfth = InstalledRelease(version: "1.8.3", build: "10865", candidate: "RC12")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183twelfth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183twelfth)
        let rc183thirteenth = InstalledRelease(version: "1.8.3", build: "10866", candidate: "RC13")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183thirteenth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183thirteenth)
        let rc183fourteenth = InstalledRelease(version: "1.8.3", build: "10867", candidate: "RC14")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183fourteenth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183fourteenth)
        let rc183fifteenth = InstalledRelease(version: "1.8.3", build: "10868", candidate: "RC15")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183fifteenth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183fifteenth)
        let rc183sixteenth = InstalledRelease(version: "1.8.3", build: "10869", candidate: "RC16")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183sixteenth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183sixteenth)
        let rc183seventeenth = InstalledRelease(version: "1.8.3", build: "10870", candidate: "RC17")
        check(.newer("v1.8.2"), 200, payload("v1.8.2"), rc183seventeenth)
        check(.available("v1.8.3"), 200, payload("v1.8.3"), rc183seventeenth)
        precondition(final182.detail == "build 10853")
        precondition(final181.detail == "build 10849")
        check(.available("v1.8.1"), 200, payload("v1.8.1"), stable)
        check(.current("v1.8.0"), 200, payload("v1.8.0"), stable)
        check(.available("v1.8.0"), 200, payload("v1.8.0"), rc)
        check(.newer("v1.7.9"), 200, payload("v1.7.9"), rc)
        check(.available("v1.10.0"), 200, payload("v1.10.0"), stable)
        check(.current("v1.8.0"), 200, payload("1.8.0+build.1"), stable)
        for tag in ["v1.8.1-rc.1", "1.08.1", "1.8", "1.8.0 ", "1.8.0\n", "v999999999999999999999.0.1", "latest", "1x8x1"] {
            if case .unavailable = ReleaseUpdatePolicy.evaluate(status: 200, data: payload(tag), installed: stable) {} else { fatalError("Invalid tag accepted: " + tag) }
        }
        for code in [404, 403, 429, 500] {
            if case .unavailable = ReleaseUpdatePolicy.evaluate(status: code, data: Data(), installed: stable) {} else { fatalError("HTTP failure accepted") }
        }
        for data in [payload("2.0.0", draft: true), payload("2.0.0", prerelease: true), Data(), Data("{}".utf8)] {
            if case .unavailable = ReleaseUpdatePolicy.evaluate(status: 200, data: data, installed: stable) {} else { fatalError("Invalid response accepted") }
        }
        precondition(ReleaseUpdatePolicy.endpoint.absoluteString == "https://api.github.com/repos/HartBeat-OS/knowledge-harvester/releases/latest")
        precondition(ReleaseUpdatePolicy.releasePage.absoluteString == "https://github.com/HartBeat-OS/knowledge-harvester/releases/latest")
        print("Release update policy tests passed (stable/current/RC/newer, invalid versions, HTTP errors and draft/prerelease rejection).")
    }
}
