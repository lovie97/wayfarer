import Foundation
import XCTest
@testable import Wayfarer

final class PairingRepairTests: XCTestCase {
    @MainActor
    func testSavedPairingCanBeReplacedWhileInterruptedSessionIsPreserved() async throws {
        let suite = "app.wayfarer.tests.repair.\(UUID().uuidString)"
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { preferences.removePersistentDomain(forName: suite) }
        let recovery = SessionRecoveryRecord.fixed(at: LocationTarget(name: "Test place", subtitle: "", latitude: 1, longitude: 2))
        let recoveryData = try JSONEncoder().encode(recovery)
        preferences.set(recoveryData, forKey: "activeSessionRecovery")
        let store = RepairTestPairingService()
        let model = AppModel(pairingService: store, preferences: preferences)
        await model.restorePairingStatus()

        XCTAssertTrue(model.hasActiveOrPendingSession)
        XCTAssertTrue(model.canModifyPairing, "Interrupted recovery must not force deletion before pairing again")
        XCTAssertEqual(model.interruptedSession, recovery)
        XCTAssertEqual(model.connectionState, .ready, "A saved record is ready to attempt a connection, not an active connection")

        _ = try await model.commitGeneratedPairingRecord(Data("replacement".utf8), hostAltIRK: nil)
        let stored = try await store.pairingRecordData()
        XCTAssertEqual(stored, Data("replacement".utf8))
        XCTAssertEqual(model.interruptedSession, recovery)
        XCTAssertEqual(preferences.data(forKey: "activeSessionRecovery"), recoveryData)
        XCTAssertTrue(model.hasActiveOrPendingSession)
        let removals = await store.removalCount()
        XCTAssertEqual(removals, 0)
    }

    @MainActor
    func testFailedReplacementPreservesSavedPairingAndInterruptedRecovery() async throws {
        let suite = "app.wayfarer.tests.repair.\(UUID().uuidString)"
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { preferences.removePersistentDomain(forName: suite) }
        let recovery = SessionRecoveryRecord.fixed(at: LocationTarget(name: "Test place", subtitle: "", latitude: 1, longitude: 2))
        let recoveryData = try JSONEncoder().encode(recovery)
        preferences.set(recoveryData, forKey: "activeSessionRecovery")
        let store = RepairTestPairingService()
        let model = AppModel(pairingService: store, preferences: preferences)
        await model.restorePairingStatus()
        let previousStatus = model.pairingStatus
        await store.rejectReplacements()

        do {
            _ = try await model.commitGeneratedPairingRecord(Data("replacement".utf8), hostAltIRK: nil)
            XCTFail("The replacement must fail")
        } catch RepairTestError.rejected { }
        let stored = try await store.pairingRecordData()
        XCTAssertEqual(stored, Data("existing".utf8))
        XCTAssertEqual(model.pairingStatus, previousStatus)
        XCTAssertEqual(model.interruptedSession, recovery)
        XCTAssertEqual(preferences.data(forKey: "activeSessionRecovery"), recoveryData)
        XCTAssertTrue(model.canModifyPairing)
        let removals = await store.removalCount()
        XCTAssertEqual(removals, 0)
    }

    @MainActor
    func testFailedFileReplacementKeepsExistingPairingAndShowsOperationFailure() async throws {
        let suite = "app.wayfarer.tests.repair.\(UUID().uuidString)"
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { preferences.removePersistentDomain(forName: suite) }
        let store = RepairTestPairingService()
        let model = AppModel(pairingService: store, preferences: preferences)
        await model.restorePairingStatus()
        let previousStatus = model.pairingStatus
        await store.rejectReplacements()

        await model.importPairingRecord(from: URL(fileURLWithPath: "/unused-test-pairing.plist"))
        XCTAssertEqual(model.pairingStatus, previousStatus)
        XCTAssertNotNil(model.pairingConnectionFailure)
        let stored = try await store.pairingRecordData()
        XCTAssertEqual(stored, Data("existing".utf8))
        XCTAssertTrue(model.canModifyPairing)
    }

    @MainActor
    func testPendingSessionPreparationBlocksPairingChangesAndDuplicateStarts() async throws {
        let suite = "app.wayfarer.tests.repair.\(UUID().uuidString)"
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { preferences.removePersistentDomain(forName: suite) }
        let store = RepairTestPairingService()
        let model = AppModel(pairingService: store, preferences: preferences)
        await model.restorePairingStatus()
        let previousStatus = model.pairingStatus
        let target = LocationTarget(name: "Test place", subtitle: "", latitude: 1, longitude: 2)
        await store.suspendNextRead()

        let pendingStart = Task { await model.startLocationSession(at: target) }
        await store.waitForSuspendedRead()
        XCTAssertFalse(model.canModifyPairing)
        XCTAssertTrue(model.hasActiveOrPendingSession)

        await model.importPairingRecord(from: URL(fileURLWithPath: "/unused-test-pairing.plist"))
        XCTAssertEqual(model.pairingStatus, previousStatus)
        let replacements = await store.replacementCount()
        XCTAssertEqual(replacements, 0, "Replacement must not race the pending record read")
        await model.removePairingRecord()
        let removals = await store.removalCount()
        XCTAssertEqual(removals, 0)
        do {
            try await model.resetApp()
            XCTFail("Reset must not erase pairing during session preparation")
        } catch BackupError.activeSession { }
        await model.startLocationSession(at: target)
        let reads = await store.readCount()
        XCTAssertEqual(reads, 1, "A duplicate start must not begin another record read")

        // Fail before the native coordinator can start; this test never connects to a device.
        await store.failSuspendedRead()
        await pendingStart.value
        XCTAssertTrue(model.canModifyPairing)
        XCTAssertFalse(model.hasActiveOrPendingSession)
    }
}

private enum RepairTestError: Error { case rejected }

private actor RepairTestPairingService: PairingService {
    private var data: Data? = Data("existing".utf8)
    private var rejectsReplacements = false
    private var removals = 0
    private var replacements = 0
    private var reads = 0
    private var shouldSuspendNextRead = false
    private var suspendedRead: CheckedContinuation<Data?, any Error>?
    private var readWaiter: CheckedContinuation<Void, Never>?
    private var summary = PairingRecordSummary(identifier: "test-existing", fingerprint: "test-fingerprint", importedAt: Date(timeIntervalSince1970: 1_700_000_000))

    func storedRecord() throws -> PairingRecordSummary? { data == nil ? nil : summary }
    func pairingRecordData() async throws -> Data? {
        reads += 1
        // An unexpected duplicate must never pass test data to the native coordinator.
        if suspendedRead != nil { return nil }
        guard shouldSuspendNextRead else { return data }
        shouldSuspendNextRead = false
        return try await withCheckedThrowingContinuation { continuation in
            suspendedRead = continuation
            readWaiter?.resume()
            readWaiter = nil
        }
    }
    func suspendNextRead() { shouldSuspendNextRead = true }
    func waitForSuspendedRead() async {
        guard suspendedRead == nil else { return }
        await withCheckedContinuation { readWaiter = $0 }
    }
    func failSuspendedRead() {
        suspendedRead?.resume(throwing: RepairTestError.rejected)
        suspendedRead = nil
    }
    func readCount() -> Int { reads }
    func replacementCount() -> Int { replacements }
    func rejectReplacements() { rejectsReplacements = true }
    func removalCount() -> Int { removals }
    func removeRecord() throws { removals += 1; data = nil }
    func importRecord(from url: URL) throws -> PairingRecordSummary {
        try storeGeneratedRecord(Data("imported".utf8), hostAltIRK: nil)
    }
    func storeGeneratedRecord(_ replacement: Data, hostAltIRK: Data?) throws -> PairingRecordSummary {
        replacements += 1
        if rejectsReplacements { throw RepairTestError.rejected }
        data = replacement
        summary = PairingRecordSummary(identifier: "test-replacement", fingerprint: "replacement-fingerprint", importedAt: .now)
        return summary
    }
}
