import Foundation
import Observation

enum ServiceConfiguration {
    static func value(_ key: String) -> String? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String else { return nil }
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty || value.contains("$(") ? nil : value
    }
    static func url(_ key: String) -> URL? {
        guard let value = value(key), let url = URL(string: value), url.host != nil else { return nil }
        guard url.scheme == "https" || (url.scheme == "http" && ["localhost", "127.0.0.1", "::1"].contains(url.host ?? "")) else { return nil }
        return url
    }
    static var baseURL: URL? { url("WayfarerServiceBaseURL") }
    static var token: String? { value("WayfarerServiceToken") }
    static var releasesURL: URL? { url("WayfarerReleasesURL") }
    static var issuesURL: URL? { url("WayfarerIssuesURL") }
    static var supportRetentionDays: Int { Int(value("WayfarerSupportRetentionDays") ?? "14") ?? 14 }
    static var analyticsConfigured: Bool { baseURL != nil && token != nil }
    static func request(path: String, data: Data?) -> URLRequest? {
        guard let baseURL, let token else { return nil }
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.httpBody = data
        request.timeoutInterval = 15
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if data != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        return request
    }
}

struct SemanticVersion: Comparable, Equatable {
    let major: Int
    let minor: Int
    let patch: Int
    init?(_ input: String) {
        var value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.first == "v" { value.removeFirst() }
        guard !value.isEmpty else { return nil }
        value = String(value.split(separator: "+", maxSplits: 1, omittingEmptySubsequences: false)[0])
        guard !value.contains("-") else { return nil }
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) && ($0.count == 1 || $0.first != "0") }), let major = Int(parts[0]), let minor = Int(parts[1]), let patch = Int(parts[2]) else { return nil }
        self.major = major; self.minor = minor; self.patch = patch
    }
    var description: String { "\(major).\(minor).\(patch)" }
    static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        return lhs.patch < rhs.patch
    }
}

struct ProductRelease: Decodable, Identifiable {
    let tag_name: String
    let html_url: URL
    let body: String?
    let draft: Bool
    let prerelease: Bool
    var id: String { version?.description ?? tag_name }
    var version: SemanticVersion? { SemanticVersion(tag_name) }
    var isStable: Bool { !draft && !prerelease && version != nil && html_url.scheme == "https" }
}

@MainActor @Observable
final class UpdateService {
    private(set) var isChecking = false
    private(set) var latest: ProductRelease?
    private(set) var message: String?
    private let preferences: UserDefaults
    init(preferences: UserDefaults = .standard) { self.preferences = preferences }
    func check(manual: Bool = false) async {
        guard !isChecking else { return }
        guard let url = ServiceConfiguration.releasesURL else {
            if manual { message = "Update checks are not configured for this build." }
            return
        }
        if !manual, let last = preferences.object(forKey: "lastUpdateCheck") as? Date, Date().timeIntervalSince(last) < 86_400 { return }
        isChecking = true
        message = nil
        defer { isChecking = false }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode), data.count <= 2_000_000 else { throw URLError(.badServerResponse) }
            let releases = try JSONDecoder().decode([ProductRelease].self, from: data)
            let current = SemanticVersion(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0") ?? SemanticVersion("1.0.0")!
            let newest = releases.filter(\.isStable).max { ($0.version!) < ($1.version!) }
            preferences.set(Date(), forKey: "lastUpdateCheck")
            guard let newest, let version = newest.version, version > current else { message = "You’re using the latest version."; latest = nil; return }
            if manual || preferences.string(forKey: "dismissedUpdateVersion") != version.description { latest = newest }
            message = "A new version is available"
        } catch { message = "Updates could not be checked. Try again when connected to the internet." }
    }
    func dismiss() {
        if let latest { preferences.set(latest.id, forKey: "dismissedUpdateVersion") }
        latest = nil
    }
}

struct SupportSnapshot: Codable {
    let appVersion: String
    let build: String
    let iosVersion: String
    let buildTimestamp: String
    let pairing: String
    let session: String
    let connectionCheck: String
    let acceptedWrites: UInt64
    let restoration: String

    var text: String {
        """
        Wayfarer Diagnostics
        App: \(appVersion) (\(build))
        iOS: \(iosVersion)
        Built: \(buildTimestamp)
        Pairing: \(pairing)
        Session: \(session)
        Connection check: \(connectionCheck)
        Accepted writes: \(acceptedWrites)
        Restoration: \(restoration)
        Excluded: coordinates, places, searches, routes, pairing keys, PINs and device identifiers.
        """
    }
}

struct SupportReceipt: Decodable { let code: String; let retentionDays: Int }

enum SupportService {
    static func submit(_ snapshot: SupportSnapshot) async throws -> SupportReceipt {
        let data = try JSONEncoder().encode(snapshot)
        guard let request = ServiceConfiguration.request(path: "v1/diagnostics", data: data) else { throw ProductServiceError.unconfigured }
        let (responseData, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode), responseData.count < 4096 else { throw ProductServiceError.failed }
        return try JSONDecoder().decode(SupportReceipt.self, from: responseData)
    }
}

enum ProductServiceError: LocalizedError {
    case unconfigured, failed
    var errorDescription: String? {
        switch self { case .unconfigured: "Support upload is not configured for this build. You can copy or save the report instead."; case .failed: "The service did not accept the report. Please try again later." }
    }
}
