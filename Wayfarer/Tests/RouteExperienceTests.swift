import XCTest
@testable import Wayfarer

final class RouteExperienceTests: XCTestCase {
    private var target: LocationTarget { LocationTarget(name: "Test destination", subtitle: "", latitude: 51.51, longitude: -0.12, coordinateSource: .imported) }
    private var points: [RouteCoordinate] { [.init(latitude: 51.50, longitude: -0.13), .init(latitude: 51.51, longitude: -0.12)] }
    private var prefs: BackupPreferences { .init(appearance: .dark, mapStyle: .hybrid, routeUnits: .kilometres, locationCompatibility: .off, walkingSpeed: 1.4, cyclingSpeed: 5.5, drivingSpeed: 13.9) }

    @MainActor func testSavedRoutePersistsModeSpeedAndCoordinateSourceAcrossRelaunch() throws {
        let suite = "app.wayfarer.tests.routes.\(UUID().uuidString)"
        let storage = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { storage.removePersistentDomain(forName: suite) }
        let model = AppModel(preferences: storage)
        let route = RoutePlan(coordinates: points, destination: target, source: .gpx)
        try model.saveRoute(route, name: "Morning ride", mode: .cycling, speed: 6.5)
        let restored = AppModel(preferences: storage)
        let saved = try XCTUnwrap(restored.savedRoutes.first)
        XCTAssertEqual(saved.name, "Morning ride")
        XCTAssertEqual(saved.mode, .cycling)
        XCTAssertEqual(saved.source, .gpx)
        XCTAssertEqual(saved.coordinates, points)
        XCTAssertEqual(saved.speedMetresPerSecond, 6.5)
        XCTAssertEqual(saved.destination.coordinateSource, .imported)
        try restored.renameRoute(saved, name: "Evening ride")
        XCTAssertEqual(AppModel(preferences: storage).savedRoutes.first?.name, "Evening ride")
        restored.removeRoute(saved)
        XCTAssertTrue(AppModel(preferences: storage).savedRoutes.isEmpty)
    }

    @MainActor func testInvalidSavedRouteCannotReplaceLibrary() throws {
        let suite = "app.wayfarer.tests.routes.\(UUID().uuidString)"
        let storage = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { storage.removePersistentDomain(forName: suite) }
        let model = AppModel(preferences: storage)
        let route = RoutePlan(coordinates: points, destination: target, source: .manual)
        try model.saveRoute(route, name: "Keep me", mode: .walking, speed: 1.4)
        XCTAssertThrowsError(try model.saveRoute(route, name: "Bad speed", mode: .walking, speed: 200))
        XCTAssertThrowsError(try model.renameRoute(model.savedRoutes[0], name: "   "))
        XCTAssertEqual(model.savedRoutes.map(\.name), ["Keep me"])
    }

    func testBackupMigratesOldFormatAndRoundTripsRoutes() throws {
        let route = SavedRoute(name: "Ride", coordinates: points, destination: target, source: .gpx, mode: .cycling, speedMetresPerSecond: 6)
        let data = try WayfarerBackup(favourites: [], history: [], savedRoutes: [route], preferences: prefs).encoded()
        XCTAssertEqual(try WayfarerBackup.decode(data).savedRoutes?.first?.coordinates, points)
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        legacy["version"] = 1; legacy.removeValue(forKey: "savedRoutes")
        XCTAssertNil(try WayfarerBackup.decode(JSONSerialization.data(withJSONObject: legacy)).savedRoutes)
        legacy["version"] = 2
        XCTAssertThrowsError(try WayfarerBackup.decode(JSONSerialization.data(withJSONObject: legacy)))
    }

    func testBackupRejectsInvalidRouteBeforeImport() throws {
        let invalid = SavedRoute(name: "Bad", coordinates: [.init(latitude: 200, longitude: 0)] + points, destination: target, source: .manual, mode: .walking, speedMetresPerSecond: 1)
        let data = try WayfarerBackup(favourites: [], history: [], savedRoutes: [invalid], preferences: prefs).encoded()
        XCTAssertThrowsError(try WayfarerBackup.decode(data))
    }

    @MainActor func testRouteSpeedUsesSelectedModeLimitsAndPreservesPlan() throws {
        let simulation = WalkingSimulationController()
        let route = RoutePlan(coordinates: points, destination: target, source: .manual)
        simulation.prepare(route: route, destination: target, mode: .driving)
        simulation.speedMetresPerSecond = 999
        XCTAssertEqual(simulation.speedMetresPerSecond, MovementMode.driving.speedRange.upperBound)
        simulation.mode = .walking
        XCTAssertEqual(simulation.speedMetresPerSecond, MovementMode.walking.speedRange.upperBound)
        for mode in MovementMode.allCases {
            simulation.mode = mode
            simulation.speedMetresPerSecond = -100
            XCTAssertEqual(simulation.speedMetresPerSecond, mode.speedRange.lowerBound)
            simulation.speedMetresPerSecond = .nan
            XCTAssertEqual(simulation.speedMetresPerSecond, mode.speedRange.lowerBound)
            simulation.speedMetresPerSecond = .infinity
            XCTAssertEqual(simulation.speedMetresPerSecond, mode.speedRange.lowerBound)
            simulation.speedMetresPerSecond = 1000
            XCTAssertEqual(simulation.speedMetresPerSecond, mode.speedRange.upperBound)
        }
        XCTAssertEqual(simulation.route?.id, route.id)
        XCTAssertEqual(simulation.distanceTravelled, 0)
        XCTAssertEqual(simulation.phase, .idle)
    }

    func testETAWithheldWhenPausedOrReconnectingAndRecomputedForSpeed() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let running = RouteActivitySnapshot(mode: .driving, destination: "Test", state: .running, remainingSeconds: 600)
        let slower = RouteActivitySnapshot(mode: .driving, destination: "Test", state: .running, remainingSeconds: 1200)
        XCTAssertNotEqual(running.subtitle(now: now), slower.subtitle(now: now))
        let paused = RouteActivitySnapshot(mode: .driving, destination: "Test", state: .paused, remainingSeconds: 600)
        XCTAssertEqual(paused.subtitle(now: now), paused.subtitle(now: now.addingTimeInterval(1000)))
        let reconnecting = RouteActivitySnapshot(mode: .driving, destination: "Test", state: .reconnecting, remainingSeconds: 600)
        XCTAssertNotEqual(reconnecting.subtitle(now: now), running.subtitle(now: now))
    }
}
