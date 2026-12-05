import XCTest
@testable import Wayfarer

final class ConnectionRetryPolicyTests: XCTestCase {
    func testRetryBudgetIsBoundedAndBacksOff() {
        var policy = ConnectionRetryPolicy()
        XCTAssertEqual(policy.nextDelay(eligible: true, now: 100), 1)
        XCTAssertEqual(policy.nextDelay(eligible: true, now: 102), 2)
        XCTAssertEqual(policy.nextDelay(eligible: true, now: 106), 4)
        XCTAssertNil(policy.nextDelay(eligible: true, now: 110))
    }

    func testStopRestoreAndExpiryEligibilityCannotSchedule() {
        var policy = ConnectionRetryPolicy()
        XCTAssertNil(policy.nextDelay(eligible: false, now: 100))
        XCTAssertEqual(policy.attempts, 0)
        XCTAssertEqual(policy.nextDelay(eligible: true, now: 101), 1)
        XCTAssertNil(policy.nextDelay(eligible: false, now: 102))
        XCTAssertEqual(policy.attempts, 1)
    }

    func testExecutionGapDoesNotRestartStaleRetryWindow() {
        var policy = ConnectionRetryPolicy()
        XCTAssertEqual(policy.nextDelay(eligible: true, now: 100), 1)
        XCTAssertNil(policy.nextDelay(eligible: true, now: 161))
    }

    func testTerminalAuthenticationAndCoordinateErrorsAreNotRetried() {
        XCTAssertFalse(ConnectionRetryPolicy.isTransient("The saved pairing is no longer valid."))
        XCTAssertFalse(ConnectionRetryPolicy.isTransient("The iPhone rejected the location operation."))
        XCTAssertFalse(ConnectionRetryPolicy.isTransient("The discovered device did not match the paired iPhone."))
        XCTAssertTrue(ConnectionRetryPolicy.isTransient("The paired iPhone did not respond in time."))
        XCTAssertTrue(ConnectionRetryPolicy.isTransient("The local developer connection is not reachable yet."))
    }

    func testPairingTransportFailuresRemainRetryableButRequiredUserActionsDoNot() {
        XCTAssertFalse(ConnectionRetryPolicy.isTransient("The iPhone rejected the saved pairing. Open Device Setup and pair this iPhone again."))
        XCTAssertFalse(ConnectionRetryPolicy.isTransient("Unlock this iPhone, keep Wayfarer open, and try connecting again."))
        XCTAssertFalse(ConnectionRetryPolicy.isTransient("Turn on Developer Mode in iPhone Settings, then try connecting again."))
        XCTAssertTrue(ConnectionRetryPolicy.isTransient("The connection ended during pairing verification. Keep LocalDevVPN connected and try again."))
        XCTAssertTrue(ConnectionRetryPolicy.isTransient("The iPhone returned an unexpected pairing response. The existing pairing was kept. Reconnect LocalDevVPN and try again."))
    }

}
