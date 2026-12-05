import Foundation

/// A bounded retry budget for one user-started session. No work is scheduled by
/// this value; the coordinator owns the lifetime and cancels it on explicit stop.
struct ConnectionRetryPolicy {
    private(set) var attempts = 0
    private var firstFailure: TimeInterval?
    let maximumAttempts: Int
    let maximumWindow: TimeInterval

    init(maximumAttempts: Int = 3, maximumWindow: TimeInterval = 60) {
        self.maximumAttempts = maximumAttempts
        self.maximumWindow = maximumWindow
    }

    mutating func nextDelay(eligible: Bool, now: TimeInterval) -> TimeInterval? {
        guard eligible, now.isFinite, attempts < maximumAttempts else { return nil }
        guard isWithinWindow(now: now) else { return nil }
        if firstFailure == nil { firstFailure = now }
        let delay = pow(2, Double(attempts))
        attempts += 1
        return delay
    }

    func isWithinWindow(now: TimeInterval) -> Bool {
        guard now.isFinite else { return false }
        guard let firstFailure else { return true }
        return now >= firstFailure && now - firstFailure <= maximumWindow
    }

    static func isTransient(_ message: String) -> Bool {
        let terminal = ["saved pairing", "pairing record", "device did not match", "outside the valid", "invalid", "rejected", "unrecognized", "Local Network access", "Unlock this iPhone", "Turn on Developer Mode"]
        return !terminal.contains { message.localizedCaseInsensitiveContains($0) }
    }
}
