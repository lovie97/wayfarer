import XCTest
@testable import Wayfarer

final class MapInteractionTests: XCTestCase {
    private let a = RouteCoordinate(latitude: 51.5, longitude: -0.13)
    private let b = RouteCoordinate(latitude: 51.51, longitude: -0.12)
    private let c = RouteCoordinate(latitude: 51.52, longitude: -0.11)

    func testFollowDoesNotReclaimCameraUntilExplicitlyEnabledAgain() {
        var policy = MapFollowPolicy()
        policy.update(following: true); XCTAssertTrue(policy.canFollow)
        policy.userInteracted(); XCTAssertFalse(policy.canFollow)
        for _ in 0..<100 { policy.update(following: true); XCTAssertFalse(policy.canFollow) }
        policy.update(following: false); policy.update(following: true)
        XCTAssertTrue(policy.canFollow)
    }
    func testUndoRedoKeepsWholeStrokesAndClearsRedoAfterEditing() {
        var draft = RouteDraft()
        draft.addWaypoint(a)
        draft.draw(b, newStroke: true); draft.draw(c, newStroke: false)
        XCTAssertEqual(draft.points, [a,b,c])
        draft.undo(); XCTAssertEqual(draft.points, [a])
        draft.redo(); XCTAssertEqual(draft.points, [a,b,c])
        draft.undo(); draft.addWaypoint(c)
        XCTAssertFalse(draft.canRedo)
        draft.clear(); XCTAssertTrue(draft.points.isEmpty)
        draft.undo(); XCTAssertEqual(draft.points, [a,c])
    }
    func testWaypointEditCanBeUndoneAndInvalidPointsAreRejected() {
        var draft = RouteDraft()
        draft.addWaypoint(a); draft.addWaypoint(b)
        draft.moveWaypoint(at: 0, to: c); XCTAssertEqual(draft.points, [c,b])
        draft.undo(); XCTAssertEqual(draft.points, [a,b])
        draft.addWaypoint(.init(latitude: .nan, longitude: 0))
        draft.moveWaypoint(at: 10, to: c)
        XCTAssertEqual(draft.points, [a,b])
    }
    func testFreehandRoadAnchorsAreBoundedAndKeepEndpoints() throws {
        let points = (0...100).map { RouteCoordinate(latitude: 51.5 + Double($0) * 0.0001, longitude: -0.13) }
        let anchors = RouteAnchorPolicy.anchors(points, freehand: true)
        XCTAssertEqual(anchors.count, 12)
        XCTAssertLessThan(try XCTUnwrap(anchors.first).distance(to: points[0]), 0.01)
        XCTAssertLessThan(try XCTUnwrap(anchors.last).distance(to: points[100]), 0.01)
        XCTAssertEqual(RouteAnchorPolicy.anchors(points, freehand: false), points)
    }
    @MainActor func testRoadLegsPreserveWaypointsAndRejectBadResponses() async throws {
        var calls = 0
        let builder = RoadRouteBuilder { from, to, mode in
            calls += 1; XCTAssertEqual(mode, .driving); return [from, to]
        }
        let path = try await builder.build(points: [a,b,c], mode: .driving, freehand: false)
        XCTAssertEqual(calls, 2); XCTAssertEqual(path, [a,b,c])
        let invalid = RoadRouteBuilder { _, _, _ in [self.a, self.a] }
        do { _ = try await invalid.build(points: [a,b], mode: .walking, freehand: false); XCTFail("Invalid path accepted") } catch {}
    }
    @MainActor func testCancelledRoadBuildNeverCallsProvider() async {
        var calls = 0
        let builder = RoadRouteBuilder { from, to, _ in calls += 1; return [from,to] }
        let task = Task { try await builder.build(points: [a,b], mode: .walking, freehand: false) }
        task.cancel()
        do { _ = try await task.value; XCTFail("Cancellation ignored") } catch {}
        XCTAssertEqual(calls, 0)
    }
    func testActivityProgressUsesConfirmedDistanceInsteadOfTime() {
        var snapshot = RouteActivitySnapshot(mode: .driving, destination: "Test", state: .running, remainingSeconds: 600, confirmedProgress: 0.42)
        XCTAssertEqual(snapshot.completedUnits, 4200)
        snapshot.confirmedProgress = 1.1; XCTAssertEqual(snapshot.completedUnits, 10_000)
        snapshot.confirmedProgress = -1; XCTAssertEqual(snapshot.completedUnits, 0)
        snapshot.confirmedProgress = .nan; XCTAssertEqual(snapshot.completedUnits, 0)
        XCTAssertTrue(Progress(totalUnitCount: -1).isIndeterminate)
    }
    @MainActor func testSessionEventsAreDeliveredWithoutSwiftUIAndVPNCallbackIsStable() throws {
        let suite = "app.wayfarer.tests.events.\(UUID().uuidString)"
        let preferences = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { preferences.removePersistentDomain(forName: suite) }
        let model = AppModel(preferences: preferences)
        var phases: [DeviceSessionPhase] = []
        model.onMovementPhase = { phases.append($0) }
        model.deviceSession.onPhaseChange?(.connecting)
        model.deviceSession.onPhaseChange?(.idle)
        XCTAssertEqual(phases, [.connecting, .idle])
        XCTAssertEqual(LocalDeviceSessionCoordinator.enableURL.absoluteString, "localdevvpn://enable?scheme=wayfarer")
        let joystick = JoystickController()
        joystick.maximumSpeed = 999
        XCTAssertEqual(joystick.maximumSpeed, MovementMode.walking.speedRange.upperBound)
        joystick.mode = .driving; joystick.maximumSpeed = 999
        XCTAssertEqual(joystick.maximumSpeed, MovementMode.driving.speedRange.upperBound)
        joystick.mode = .cycling
        XCTAssertEqual(joystick.maximumSpeed, MovementMode.cycling.speedRange.upperBound)
    }
}
