import Foundation
import Observation

struct ReleaseVersion: Comparable, Equatable {
    let version: SemanticVersion
    let build: Int
    init(version: SemanticVersion, build: Int) { self.version = version; self.build = max(0, build) }
    init?(tag: String) {
        guard let match = tag.range(of: #"^v?[0-9]+\.[0-9]+\.[0-9]+(?:-build[1-9][0-9]*)?\z"#, options: .regularExpression),
              match == tag.startIndex..<tag.endIndex else { return nil }
        let parts = tag.components(separatedBy: "-build")
        guard parts.count <= 2, let version = SemanticVersion(parts[0]) else { return nil }
        if parts.count == 2 {
            let number = parts[1]
            guard !number.isEmpty, number.allSatisfy({ $0.isASCII && $0.isNumber }), number.first != "0",
                  let build = Int(number), build > 0 else { return nil }
            self.init(version: version, build: build)
        } else { self.init(version: version, build: 0) }
    }
    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.version == rhs.version ? lhs.build < rhs.build : lhs.version < rhs.version
    }
}

struct ProductRelease: Decodable, Identifiable {
    struct Asset: Decodable {
        let name: String
        let browser_download_url: URL
        let state: String?
    }
    let tag_name: String
    let html_url: URL
    let body: String?
    let draft: Bool
    let prerelease: Bool
    let assets: [Asset]?
    var id: String { tag_name }
    var releaseVersion: ReleaseVersion? { ReleaseVersion(tag: tag_name) }
    var version: SemanticVersion? { releaseVersion?.version }
    var displayName: String {
        guard let releaseVersion else { return tag_name }
        return releaseVersion.build > 0 ? "\(releaseVersion.version.description) (\(releaseVersion.build))" : releaseVersion.version.description
    }
    var isStable: Bool { !draft && !prerelease && releaseVersion != nil && html_url.scheme == "https" }

    /// Handoff is limited to the IPA belonging to this release in the same repository.
    /// UpdateService separately verifies that repository against the configured feed.
    var ipaURL: URL? {
        guard let version, html_url.scheme == "https", html_url.host == "github.com",
              html_url.user == nil, html_url.password == nil, html_url.port == nil,
              html_url.query == nil, html_url.fragment == nil else { return nil }
        let path = html_url.path.split(separator: "/").map(String.init)
        guard path.count == 5, path[2] == "releases", path[3] == "tag", path[4] == tag_name else { return nil }
        let filename = "Wayfarer-\(version.description)-unsigned.ipa"
        let expected = URL(string: "https://github.com/\(path[0])/\(path[1])/releases/download/\(tag_name)/\(filename)")
        return assets?.first(where: { $0.name == filename && $0.state == "uploaded" && $0.browser_download_url == expected })?.browser_download_url
    }
    var sideStoreInstallURL: URL? {
        guard let ipaURL else { return nil }
        var components = URLComponents()
        components.scheme = "sidestore"; components.host = "install"
        components.queryItems = [URLQueryItem(name: "url", value: ipaURL.absoluteString)]
        return components.url
    }
}

@MainActor @Observable
final class UpdateService {
    typealias Loader = (URLRequest) async throws -> (Data, URLResponse)
    private(set) var isChecking = false
    private(set) var latest: ProductRelease?
    private(set) var message: String?
    let includesPreviews: Bool
    private let preferences: UserDefaults
    private let feedURL: URL?
    private let installed: ReleaseVersion?
    private let loader: Loader
    private let now: () -> Date
    private static let checkKey = "lastUpdateCheck.v2"
    private static let dismissedKey = "dismissedUpdateRelease.v2"
    static let guideURL = URL(string: "https://lovie97.github.io/wayfarer/#help-updates")!

    init(preferences: UserDefaults = .standard, feedURL: URL? = ServiceConfiguration.releasesURL,
         installed: ReleaseVersion? = nil, includesPreviews: Bool? = nil,
         now: @escaping () -> Date = Date.init,
         loader: @escaping Loader = { try await URLSession.shared.data(for: $0) }) {
        self.preferences = preferences; self.feedURL = feedURL; self.loader = loader; self.now = now
        self.includesPreviews = includesPreviews ?? (ServiceConfiguration.value("WayfarerUpdateChannel") == "preview")
        if let installed { self.installed = installed }
        else if let version = SemanticVersion(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""),
                let build = Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "") {
            self.installed = ReleaseVersion(version: version, build: build)
        } else { self.installed = nil }
    }
    private func isEligible(_ release: ProductRelease, feed: URL) -> Bool {
        guard !release.draft, includesPreviews || !release.prerelease, release.releaseVersion != nil,
              feed.scheme == "https", feed.host == "api.github.com", feed.user == nil, feed.password == nil, feed.port == nil else { return false }
        let parts = feed.path.split(separator: "/").map(String.init)
        guard parts.count == 4, parts[0] == "repos", parts[3] == "releases" else { return false }
        return release.html_url == URL(string: "https://github.com/\(parts[1])/\(parts[2])/releases/tag/\(release.tag_name)")
    }
    func check(manual: Bool = false) async {
        guard !isChecking else { return }
        guard let feedURL, let installed else {
            if manual { message = "Update checks are not configured for this build." }
            return
        }
        if !manual, let last = preferences.object(forKey: Self.checkKey) as? Date,
           now().timeIntervalSince(last) >= 0, now().timeIntervalSince(last) < 86_400 { return }
        isChecking = true; message = nil
        // A failed network attempt is also throttled; manual checks can always retry.
        preferences.set(now(), forKey: Self.checkKey)
        defer { isChecking = false }
        do {
            var request = URLRequest(url: feedURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            let (data, response) = try await loader(request)
            guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode), data.count <= 2_000_000 else { throw URLError(.badServerResponse) }
            let releases = try JSONDecoder().decode([ProductRelease].self, from: data)
            guard let newest = releases.filter({ isEligible($0, feed: feedURL) }).max(by: { $0.releaseVersion! < $1.releaseVersion! }) else {
                latest = nil; message = "No published releases were found on this update channel."; return
            }
            guard newest.releaseVersion! > installed else { latest = nil; message = "You’re using the latest version."; return }
            latest = manual || preferences.string(forKey: Self.dismissedKey) != newest.id ? newest : nil
            message = "A new version is available"
        } catch { message = "Updates could not be checked. Try again when connected to the internet." }
    }
    func dismiss() {
        if let latest { preferences.set(latest.id, forKey: Self.dismissedKey) }
        latest = nil
    }
#if DEBUG
    func loadUITestRelease() {
        guard ProcessInfo.processInfo.arguments.contains("--ui-testing") else { return }
        let page = "https://github.com/lovie97/wayfarer/releases/tag/v99.0.0-build999"
        let asset = "https://github.com/lovie97/wayfarer/releases/download/v99.0.0-build999/Wayfarer-99.0.0-unsigned.ipa"
        let data = Data("""
        {"tag_name":"v99.0.0-build999","html_url":"\(page)","body":"Update handoff preview","draft":false,"prerelease":true,"assets":[{"name":"Wayfarer-99.0.0-unsigned.ipa","browser_download_url":"\(asset)","state":"uploaded"}]}
        """.utf8)
        latest = try? JSONDecoder().decode(ProductRelease.self, from: data)
    }
#endif
}
