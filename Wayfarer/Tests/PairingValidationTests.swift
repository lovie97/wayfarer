import CryptoKit
import XCTest
@testable import Wayfarer

final class PairingValidationTests: XCTestCase {
    func testImportRequiresRemoteDiscoveryIdentity() async throws {
        let store = SecurePairingService(service: "app.wayfarer.tests.\(UUID().uuidString)")
        let key = Curve25519.Signing.PrivateKey()
        let record: [String: Any] = ["identifier": "test", "private_key": key.rawRepresentation, "public_key": key.publicKey.rawRepresentation]
        let data = try PropertyListSerialization.data(fromPropertyList: record, format: .binary, options: 0)
        do {
            _ = try await store.storeGeneratedRecord(data, hostAltIRK: nil)
            XCTFail("Missing alt_irk must fail before a later connection attempt")
        } catch PairingServiceError.missingDeviceIdentity {
            // Expected; no Keychain write occurs for an incomplete record.
        }
        try await store.removeRecord()
    }
}
