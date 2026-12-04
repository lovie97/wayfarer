import Foundation

@main
struct DataPolicyChecks {
    static func main() throws {
        var checks = 0
        func expect(_ value: @autoclosure () -> Bool, _ message: String) {
            precondition(value(), message); checks += 1
        }
        expect(SemanticVersion("v1.10.0")! > SemanticVersion("1.9.9")!, "Numeric semver order")
        expect(SemanticVersion("1.0.0-beta.1") == nil, "Prereleases excluded")
        expect(SemanticVersion("1.0.0+build.9") == SemanticVersion("1.0.0"), "Build metadata ignored")
        for invalid in ["", "+", "v", "1.2", "1.2.3.4", "01.2.3", "1.2.-1", "garbage"] { expect(SemanticVersion(invalid) == nil, "Malformed version rejected") }
        expect(RouteUnits.miles.distanceString(402.335).hasSuffix("yd"), "Imperial short distance")
        expect(RouteUnits.miles.distanceString(402.336).hasSuffix("mi"), "Imperial threshold")
        expect(RouteUnits.kilometres.distanceString(999).hasSuffix("m"), "Metric short distance")
        expect(RouteUnits.kilometres.distanceString(1000).hasSuffix("km"), "Metric threshold")
        expect(abs(RouteUnits.miles.metresPerSecond(RouteUnits.miles.displaySpeed(5.5)) - 5.5) < 0.000001, "Speed round trip")
        let manual = LocationTarget(name: "Beijing", subtitle: "", latitude: 39.9042, longitude: 116.4074, coordinateSource: .manual)
        let map = LocationTarget(name: "Beijing", subtitle: "", latitude: 39.9042, longitude: 116.4074, coordinateSource: .map, countryCode: "CN")
        expect(LocationCompatibility.automatic.deviceTarget(manual) == manual, "Manual coords unchanged in Auto")
        expect(LocationCompatibility.off.deviceTarget(map) == map, "Off is identity")
        expect(LocationCompatibility.automatic.deviceTarget(map) != map, "Map point corrected")
        expect(LocationCompatibility.force.deviceTarget(manual) != manual, "Force corrects manual")
        let outside = LocationTarget(name: "London", subtitle: "", latitude: 51.5, longitude: -0.1)
        expect(LocationCompatibility.force.deviceTarget(outside) == outside, "Outside region unchanged")
        let prefs = BackupPreferences(appearance: .dark, mapStyle: .hybrid, routeUnits: .miles, locationCompatibility: .off, walkingSpeed: 1.4, cyclingSpeed: 5.5, drivingSpeed: 13.9)
        let backup = WayfarerBackup(favourites: [manual], history: [outside], preferences: prefs)
        let bytes = try backup.encoded()
        let restored = try WayfarerBackup.decode(bytes)
        expect(restored.favourites == [manual] && restored.history == [outside], "Backup round trip")
        let object = try JSONSerialization.jsonObject(with: bytes) as! [String: Any]
        expect(Set(object.keys) == ["format", "version", "createdAt", "favourites", "history", "preferences"], "No credentials, sessions or analytics in export")
        var invalid = object; invalid["version"] = 999
        do { _ = try WayfarerBackup.decode(JSONSerialization.data(withJSONObject: invalid)); preconditionFailure("Unsupported version accepted") } catch { checks += 1 }
        invalid = object
        var locations = object["favourites"] as! [[String: Any]]; locations[0]["latitude"] = 91.0; invalid["favourites"] = locations
        do { _ = try WayfarerBackup.decode(JSONSerialization.data(withJSONObject: invalid)); preconditionFailure("Out of range point accepted") } catch { checks += 1 }
        invalid = object
        var settings = object["preferences"] as! [String: Any]; settings["walkingSpeed"] = 999; invalid["preferences"] = settings
        do { _ = try WayfarerBackup.decode(JSONSerialization.data(withJSONObject: invalid)); preconditionFailure("Invalid speed accepted") } catch { checks += 1 }
        let report = SupportSnapshot(appVersion: "1.0.0", build: "1", iosVersion: "27.0", buildTimestamp: "2026-12-04T12:00:00Z", pairing: "Ready", session: "Active", connectionCheck: "Passed", acceptedWrites: 12, restoration: "Not confirmed")
        let reportObject = try JSONSerialization.jsonObject(with: JSONEncoder().encode(report)) as! [String: Any]
        expect(!reportObject.keys.contains("coordinates") && !reportObject.keys.contains("pairingRecord"), "Support report only typed safe fields")
        print("Passed \(checks) data-policy checks")
    }
}
