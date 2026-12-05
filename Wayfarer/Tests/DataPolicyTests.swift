import XCTest
@testable import Wayfarer

final class DataPolicyTests: XCTestCase {
    func testSemanticVersionsAreNumericAndIgnorePrereleases() {
        XCTAssertGreaterThan(SemanticVersion("v1.10.0")!, SemanticVersion("1.9.9")!)
        XCTAssertNil(SemanticVersion("1.0.0-beta.1"))
        XCTAssertNil(SemanticVersion("+"))
        XCTAssertNil(SemanticVersion("01.0.0"))
        XCTAssertEqual(SemanticVersion("1.2.3+build.4"), SemanticVersion("1.2.3"))
    }
    func testDistanceBoundariesAndSpeedConversion() {
        XCTAssertTrue(RouteUnits.miles.distanceString(402.335).hasSuffix("yd"))
        XCTAssertTrue(RouteUnits.miles.distanceString(402.336).hasSuffix("mi"))
        XCTAssertTrue(RouteUnits.kilometres.distanceString(1000).hasSuffix("km"))
        XCTAssertEqual(RouteUnits.miles.metresPerSecond(RouteUnits.miles.displaySpeed(7)), 7, accuracy: 0.00001)
    }
    func testAutomaticCorrectionPreservesManualCoordinates() {
        let target = LocationTarget(name: "Example", subtitle: "", latitude: 39.9042, longitude: 116.4074, coordinateSource: .manual)
        XCTAssertEqual(LocationCompatibility.automatic.deviceTarget(target), target)
        XCTAssertNotEqual(LocationCompatibility.force.deviceTarget(target), target)
    }
    func testAutomaticCorrectionDoesNotTransformOtherCountriesInsideMathBounds() {
        for target in [
            LocationTarget(name: "Delhi", subtitle: "", latitude: 28.6, longitude: 77.2, countryCode: "IN"),
            LocationTarget(name: "Tokyo", subtitle: "", latitude: 35.7, longitude: 139.7, countryCode: "JP"),
            LocationTarget(name: "Unknown", subtitle: "", latitude: 39.9, longitude: 116.4)
        ] { XCTAssertEqual(LocationCompatibility.automatic.deviceTarget(target), target) }
        let china = LocationTarget(name: "Beijing", subtitle: "", latitude: 39.9, longitude: 116.4, countryCode: "CN")
        XCTAssertNotEqual(LocationCompatibility.automatic.deviceTarget(china), china)
    }
    func testBackupValidationAndCredentialExclusion() throws {
        let target = LocationTarget(name: "Example", subtitle: "", latitude: 39, longitude: 116)
        let prefs = BackupPreferences(appearance: .automatic, mapStyle: .standard, routeUnits: .kilometres, locationCompatibility: .off, walkingSpeed: 1.4, cyclingSpeed: 5.5, drivingSpeed: 13.9)
        let data = try WayfarerBackup(favourites: [target], history: [], preferences: prefs).encoded()
        XCTAssertEqual(try WayfarerBackup.decode(data).favourites, [target])
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(json.keys), Set(["format", "version", "createdAt", "favourites", "history", "preferences", "savedRoutes"]))
        json["version"] = 999
        XCTAssertThrowsError(try WayfarerBackup.decode(JSONSerialization.data(withJSONObject: json)))
    }
    func testBackupRejectsCorruptCoordinatesBeforeImport() throws {
        let target = LocationTarget(name: "Example", subtitle: "", latitude: 91, longitude: 116)
        let prefs = BackupPreferences(appearance: .automatic, mapStyle: .standard, routeUnits: .kilometres, locationCompatibility: .off, walkingSpeed: 1.4, cyclingSpeed: 5.5, drivingSpeed: 13.9)
        let data = try WayfarerBackup(favourites: [target], history: [], preferences: prefs).encoded()
        XCTAssertThrowsError(try WayfarerBackup.decode(data))
    }
}
