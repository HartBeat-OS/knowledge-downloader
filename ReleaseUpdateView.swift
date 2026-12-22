import SwiftUI
import Foundation
import AppKit

@MainActor
final class ReleaseUpdateState: ObservableObject {
    @Published private(set) var result: ReleaseCheckResult = .checking
    @Published var retry = 0

    func check(installed: InstalledRelease) async {
        result = .checking
        // No credentials, cookies, installed-version parameters or persistent cache.
        let config = URLSessionConfiguration.ephemeral
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.urlCache = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 10
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: ReleaseUpdatePolicy.endpoint)
        request.httpMethod = "GET"
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await session.data(for: request)
            guard !Task.isCancelled else { return }
            guard let http = response as? HTTPURLResponse,
                  http.url == ReleaseUpdatePolicy.endpoint else {
                result = .unavailable("The GitHub response could not be verified.")
                return
            }
            result = ReleaseUpdatePolicy.evaluate(status: http.statusCode, data: data, installed: installed)
        } catch {
            guard !Task.isCancelled else { return }
            result = .unavailable("GitHub could not be reached. Check your connection or try again later.")
        }
    }
}

@MainActor
struct ReleaseUpdateView: View {
    @StateObject private var checker = ReleaseUpdateState()
    private let installed = InstalledRelease()

    private var latest: String {
        switch checker.result {
        case .checking: return "Checking…"
        case .available(let v), .current(let v), .newer(let v): return v
        case .unavailable: return "Not verified"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Installed version").font(.caption).foregroundStyle(.secondary)
                    Text(installed.label).font(.title2.bold())
                    Text(installed.detail).font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
                Divider()
                VStack(alignment: .leading, spacing: 3) {
                    Text("Latest public release").font(.caption).foregroundStyle(.secondary)
                    Text(latest).font(.title2.bold())
                    Text("GitHub").font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }.fixedSize(horizontal: false, vertical: true)
            switch checker.result {
            case .checking:
                HStack { ProgressView().controlSize(.small); Text("Checking for updates…") }
            case .available:
                HStack {
                    Label("Update available", systemImage: "arrow.up.circle.fill").foregroundStyle(Color.green)
                    Spacer()
                    Button { NSWorkspace.shared.open(ReleaseUpdatePolicy.releasePage) } label: {
                        Label("Download Latest Version", systemImage: "arrow.up.right.square")
                    }.buttonStyle(.borderedProminent)
                }
                Text("Open GitHub to review the release and install it yourself.").font(.caption).foregroundStyle(.secondary)
            case .current:
                Label("You're running the latest version.", systemImage: "checkmark.circle.fill").foregroundStyle(Color.green)
            case .newer:
                Text("Installed version is newer than the published stable release. No downgrade is offered.").font(.caption)
            case .unavailable(let message):
                HStack {
                    Label("Unable to check for updates", systemImage: "exclamationmark.circle").foregroundStyle(Color.orange)
                    Spacer()
                    Button("Retry") { checker.retry += 1 }
                }
                Text(message).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.035)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.28), lineWidth: 1))
        .task(id: checker.retry) { await checker.check(installed: installed) }
    }
}
