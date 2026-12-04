import CryptoKit
import Foundation

enum UsageAnalyticsEvent: String, CaseIterable {
    case appActivated, onboardingCompleted, pairingCompleted
    case fixedLocationStarted, walkingStarted, drivingStarted, cyclingStarted, joystickStarted
    case activeLocationUpdated, connectionHelpShown, connectionRetried, recoveredSession
}

enum UsageFailureStage: String, CaseIterable { case pairing, discovery, authentication, locationWrite, restoration, scheduler }
enum UsageSchedulerStatus: String { case notRequested, registered, running, unavailable }
enum UsageFailureDisposition: String { case recoverable, terminal }

struct UsageSignal: Encodable {
    let event: String
    let installation: String
    let version: String
    let build: String
    let timestamp: String
    let ios: String
    let stage: String?
    let disposition: String?
    let scheduler: String?
}

/// Fixed schema: callers cannot attach coordinates, keys or arbitrary error text.
@MainActor
final class UsageAnalyticsService {
    static let installReportedKey = "countryInstallCountReported"
    private static let identityKey = "anonymousUsageIdentifier"
    private let preferences: UserDefaults
    private let session: URLSession
    private var tasks: [UUID: Task<Void, Never>] = [:]
    private var lastActivation: Date?
    private var reportedFailures = Set<String>()
    private var installTask: Task<Void, Never>?

    init(preferences: UserDefaults = .standard) {
        self.preferences = preferences
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 12
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        session = URLSession(configuration: configuration)
    }

    func recordActivation(enabled: Bool) {
        guard enabled else { return }
        if let lastActivation, Date().timeIntervalSince(lastActivation) < 3 { return }
        lastActivation = Date()
        record(.appActivated, enabled: enabled)
    }

    func record(_ event: UsageAnalyticsEvent, enabled: Bool) {
        guard enabled, ServiceConfiguration.analyticsConfigured else { return }
        send(event: event.rawValue)
    }

    func recordFailure(stage: UsageFailureStage, disposition: UsageFailureDisposition, scheduler: UsageSchedulerStatus = .notRequested, enabled: Bool) {
        guard enabled, ServiceConfiguration.analyticsConfigured else { return }
        let signature = "\(stage.rawValue):\(disposition.rawValue):\(scheduler.rawValue)"
        if disposition == .recoverable, !reportedFailures.insert(signature).inserted { return }
        send(event: "operationFailed", stage: stage.rawValue, disposition: disposition.rawValue, scheduler: scheduler.rawValue)
    }

    func revokeLocalIdentity() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
        preferences.removeObject(forKey: Self.identityKey)
        lastActivation = nil
        reportedFailures.removeAll()
    }

    /// Separate capability: no installation ID or event body is sent.
    /// The successful-report flag survives app reset; the server stores only country totals.
    func reportInstallCountryIfNeeded() {
        guard !preferences.bool(forKey: Self.installReportedKey), installTask == nil,
              let request = ServiceConfiguration.request(path: "v1/install", data: nil) else { return }
        installTask = Task { [weak self] in
            guard let self else { return }
            defer { self.installTask = nil }
            do {
                let (_, response) = try await session.data(for: request)
                guard !Task.isCancelled, let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode) else { return }
                preferences.set(true, forKey: Self.installReportedKey)
            } catch { /* Retry on the next foreground activation. */ }
        }
    }

    private func send(event: String, stage: String? = nil, disposition: String? = nil, scheduler: String? = nil) {
        let signal = UsageSignal(event: event, installation: hashedIdentity(),
            version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown",
            build: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unknown",
            timestamp: ISO8601DateFormatter().string(from: Date()), ios: ProcessInfo.processInfo.operatingSystemVersionString,
            stage: stage, disposition: disposition, scheduler: scheduler)
        guard let data = try? JSONEncoder().encode(signal), let request = ServiceConfiguration.request(path: "v1/events", data: data) else { return }
        let id = UUID()
        tasks[id] = Task { [weak self] in
            guard let self else { return }
            defer { self.tasks.removeValue(forKey: id) }
            guard !Task.isCancelled else { return }
            _ = try? await session.data(for: request)
        }
    }

    private func hashedIdentity() -> String {
        let identity: String
        if let existing = preferences.string(forKey: Self.identityKey) { identity = existing }
        else { identity = UUID().uuidString; preferences.set(identity, forKey: Self.identityKey) }
        return SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
