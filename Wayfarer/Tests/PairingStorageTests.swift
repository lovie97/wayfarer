import CryptoKit
import Foundation
import XCTest
@testable import Wayfarer

final class PairingStorageTests: XCTestCase {
    func testDeviceKeychainRoundTripAndInvalidReplacementPreservesIdentity() async throws {
        let store = SecurePairingService(service: "app.wayfarer.tests.\(UUID().uuidString)")
        let key = Curve25519.Signing.PrivateKey()
        let data = try PropertyListSerialization.data(fromPropertyList: [
            "identifier": "fixture-device",
            "private_key": key.rawRepresentation,
            "public_key": key.publicKey.rawRepresentation,
            "alt_irk": Data(repeating: 7, count: 16)
        ], format: .binary, options: 0)
        do {
            let initial = try await store.storedRecord()
            XCTAssertNil(initial)
            let summary = try await store.storeGeneratedRecord(data, hostAltIRK: Data(repeating: 1, count: 16))
            XCTAssertEqual(summary.identifier, "fixture-device")
            let recovered = try await store.pairingRecordData()
            XCTAssertEqual(recovered, data)
            do {
                _ = try await store.storeGeneratedRecord(Data("not a pairing file".utf8), hostAltIRK: nil)
                XCTFail("Malformed data must not replace a valid pairing")
            } catch { }
            let unchanged = try await store.pairingRecordData()
            XCTAssertEqual(unchanged, data)
            try await store.removeRecord()
            let removed = try await store.storedRecord()
            XCTAssertNil(removed)
        } catch {
            try? await store.removeRecord()
            throw error
        }
    }

    func testMismatchedSigningKeysAreRejectedBeforeStorage() async throws {
        let store = SecurePairingService(service: "app.wayfarer.tests.\(UUID().uuidString)")
        let data = try PropertyListSerialization.data(fromPropertyList: [
            "identifier": "invalid-fixture",
            "private_key": Curve25519.Signing.PrivateKey().rawRepresentation,
            "public_key": Curve25519.Signing.PrivateKey().publicKey.rawRepresentation,
            "alt_irk": Data(repeating: 0, count: 16)
        ], format: .binary, options: 0)
        do {
            _ = try await store.storeGeneratedRecord(data, hostAltIRK: nil)
            XCTFail("A mismatched signing identity must be rejected")
        } catch PairingServiceError.keyMismatch { }
    }
}
