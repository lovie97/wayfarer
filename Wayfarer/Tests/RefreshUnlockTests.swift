import AppIntents
import XCTest
@testable import Wayfarer

final class RefreshUnlockTests: XCTestCase {
    func testRefreshCheckpointRequiresAuthenticationOnThisDevice() {
        // Regression guard: remote Watch authentication must not satisfy this action,
        // because the following SideStore operation needs the iPhone itself unlocked.
        XCTAssertEqual(UnlockForRefreshIntent.authenticationPolicy, .requiresLocalDeviceAuthentication)
        XCTAssertTrue(UnlockForRefreshIntent.isDiscoverable)
        XCTAssertEqual(UnlockForRefreshIntent.supportedModes, .background)
    }
}
