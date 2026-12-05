import CoreLocation
import Foundation
import MapKit
import Observation

enum WalkingPace: Double, CaseIterable, Identifiable {
    case relaxed = 1.0, normal = 1.4, brisk = 1.8
    var id: Self { self }
    var title: String { switch self { case .relaxed: "Relaxed"; case .normal: "Normal"; case .brisk: "Brisk" } }
    var metresPerSecond: Double { rawValue }
}
enum WalkingSimulationPhase: Equatable { case idle, preparing, walking, paused, arrived, stopping, failed(String) }

@MainActor @Observable
final class WalkingSimulationController {
    private(set) var phase: WalkingSimulationPhase = .idle
    private(set) var currentCoordinate: CLLocationCoordinate2D?
    private(set) var distanceTravelled = 0.0
    private(set) var totalDistance = 0.0
    private(set) var liveSpeed = 0.0
    private(set) var isReconnecting = false
    private(set) var destination: LocationTarget?
    private(set) var route: RoutePlan?
    var mode: MovementMode = .walking {
        didSet { requestedSpeed = min(mode.speedRange.upperBound, max(mode.speedRange.lowerBound, requestedSpeed)) }
    }
    private var requestedSpeed = 1.4
    var speedMetresPerSecond: Double {
        get { requestedSpeed }
        set {
            guard newValue.isFinite else { return }
            requestedSpeed = min(mode.speedRange.upperBound, max(mode.speedRange.lowerBound, newValue))
            // Preparing a preview must not overwrite an existing session checkpoint.
            if isRunning { checkpoint() }
        }
    }
    var pace: WalkingPace = .normal { didSet { speedMetresPerSecond = pace.rawValue } }
    @ObservationIgnored private var integrator = MotionIntegrator()
    @ObservationIgnored private var path = MotionPath(points: [])
    @ObservationIgnored private var movementTask: Task<Void, Never>?
    @ObservationIgnored private weak var appModel: AppModel?
    @ObservationIgnored private var pauseWhenStarted = false
    @ObservationIgnored private var acceptedDistance = 0.0
    @ObservationIgnored private var waitingForArrival = false
    @ObservationIgnored private var wasPausedBeforeReconnect: Bool?
    @ObservationIgnored private var routeCoordinateSource: CoordinateSource = .map
    var progress: Double { totalDistance > 0 ? min(1, distanceTravelled / totalDistance) : 0 }
    var remainingDistance: Double { max(0, totalDistance - distanceTravelled) }
    var remainingDuration: Double {
        let cruise = remainingDistance / max(speedMetresPerSecond, 0.1)
        let turns = path.turns.filter { $0.distance > distanceTravelled }
        switch mode {
        case .walking: return cruise
        case .cycling: return cruise + Double(turns.count) * 1.2
        case .driving: return cruise + Double(turns.count) * 2 + min(speedMetresPerSecond / 3.6, cruise / 2)
        }
    }
    var locksDestination: Bool { switch phase { case .preparing, .walking, .paused, .arrived, .stopping: true; default: false } }
    var isRunning: Bool { phase == .walking || phase == .paused }

    func prepare(route: RoutePlan, destination: LocationTarget, mode: MovementMode? = nil) {
        movementTask?.cancel(); movementTask = nil
        self.route = route; path = route.path; totalDistance = path.length
        routeCoordinateSource = route.source == .gpx ? .imported : .map
        self.destination = destination; distanceTravelled = 0; currentCoordinate = nil; liveSpeed = 0
        if let mode { self.mode = mode }
        integrator.reset(); pauseWhenStarted = false; acceptedDistance = 0; waitingForArrival = false; isReconnecting = false; wasPausedBeforeReconnect = nil
        phase = path.points.count >= 2 ? .idle : .failed("This route needs at least two different points.")
    }

#if DEBUG
    func loadUITestRunningRoute(_ route: RoutePlan, mode: MovementMode) {
        guard ProcessInfo.processInfo.arguments.contains("--ui-testing") else { return }
        prepare(route: route, destination: route.destination, mode: mode)
        speedMetresPerSecond = mode == .driving ? 13.9 : mode == .cycling ? 5.5 : 1.4
        distanceTravelled = totalDistance * 0.25; acceptedDistance = distanceTravelled
        currentCoordinate = path.coordinate(at: distanceTravelled)?.coordinate
        phase = .walking
    }
#endif

    func prepareRecovered(route: RoutePlan, recovery: SessionRecoveryRecord) {
        prepare(route: route, destination: route.destination, mode: recovery.movementMode)
        speedMetresPerSecond = recovery.speedMetresPerSecond ?? recovery.walkingPaceMetresPerSecond ?? 1.4
        pauseWhenStarted = recovery.isPaused ?? false
        routeCoordinateSource = recovery.lastReportedLocation.coordinateSource ?? .map
    }

    func prepareReturnTrip() -> RoutePlan? {
        guard let original = route, let first = original.coordinates.first else { return nil }
        let points = phase == .arrived ? Array(original.coordinates.reversed()) : path.reversedBack(from: distanceTravelled)
        guard points.count >= 2 else { return nil }
        let target = LocationTarget(name: "Route Start", subtitle: "Return journey", latitude: first.latitude, longitude: first.longitude, coordinateSource: routeCoordinateSource, countryCode: original.destination.countryCode)
        let reversed = RoutePlan(coordinates: points, destination: target, source: original.source)
        prepare(route: reversed, destination: target)
        return reversed
    }

    func start(using model: AppModel) async {
        guard let route, let destination, let first = path.points.first else { return }
        guard case .paired = model.pairingStatus else { phase = .failed("Pair this iPhone before starting a route."); return }
        self.appModel = model
        movementTask?.cancel(); integrator.reset(); distanceTravelled = 0; currentCoordinate = first.coordinate; phase = .preparing
        await model.startMovementLocationSession(at: target(at: first), destination: destination, mode: mode, speedMetresPerSecond: speedMetresPerSecond, route: route.coordinates)
        if case .active(let accepted) = model.deviceSession.phase, phase == .preparing, RouteCoordinate(accepted.coordinate).distance(to: first) < 0.5 { beginMovement(using: model) }
        if case .idle = model.deviceSession.phase, phase == .preparing { phase = .failed("The route could not start. Check Device Setup.") }
    }

    func togglePause() {
        guard !isReconnecting else { return }
        if phase == .walking { phase = .paused; liveSpeed = 0 }
        else if phase == .paused { phase = .walking }
        checkpoint()
    }
    func stop(using session: LocalDeviceSessionCoordinator) { movementTask?.cancel(); movementTask = nil; liveSpeed = 0; phase = .stopping; session.stop() }
    func handleDeviceSessionPhase(_ state: DeviceSessionPhase, deviceSession: LocalDeviceSessionCoordinator) {
        switch state {
        case .active(let accepted):
            guard locksDestination else { return }
            let point = RouteCoordinate(accepted.coordinate)
            if isReconnecting {
                phase = wasPausedBeforeReconnect == true ? .paused : .walking
                isReconnecting = false; wasPausedBeforeReconnect = nil
            }
            if phase == .preparing, let first = path.points.first, point.distance(to: first) < 0.5, let appModel { beginMovement(using: appModel) }
            acceptedDistance = path.closestDistance(to: point, near: integrator.distance)
            if waitingForArrival, let destination, point.distance(to: RouteCoordinate(destination.coordinate)) < 0.5 {
                acceptedDistance = totalDistance; distanceTravelled = totalDistance; currentCoordinate = destination.coordinate
                phase = .arrived; liveSpeed = 0; movementTask?.cancel(); waitingForArrival = false
                appModel?.holdCurrentLocation()
                publishActivity(force: true)
                return
            }
            checkpoint()
        case .discovering, .connecting, .openingLocalDevVPN:
            if deviceSession.isReconnecting { suspendForReconnect(deviceSession) }
        case .stopping: if locksDestination { movementTask?.cancel(); liveSpeed = 0; phase = .stopping }
        case .idle: if phase == .stopping { reset() }
        case .failed(let message): if locksDestination { movementTask?.cancel(); liveSpeed = 0; phase = .failed(message) }
        default: break
        }
    }
    func reset() { appModel?.deviceSession.updateRouteActivity(nil, force: true); movementTask?.cancel(); movementTask = nil; route = nil; path = MotionPath(points: []); currentCoordinate = nil; destination = nil; distanceTravelled = 0; totalDistance = 0; liveSpeed = 0; isReconnecting = false; wasPausedBeforeReconnect = nil; waitingForArrival = false; phase = .idle }

    private func beginMovement(using model: AppModel) {
        guard phase == .preparing else { return }
        phase = pauseWhenStarted ? .paused : .walking
        movementTask?.cancel()
        movementTask = Task { @MainActor [weak self, weak model] in
            let clock = ContinuousClock(); var previous = clock.now
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
                guard let self, let model else { return }
                let now = clock.now; let components = previous.duration(to: now).components
                let elapsed = Double(components.seconds) + Double(components.attoseconds) / 1e18
                previous = now
                guard self.phase == .walking || self.phase == .paused else { return }
                self.integrator.advance(elapsed: elapsed, path: self.path, mode: self.mode, targetSpeed: self.speedMetresPerSecond, paused: self.phase == .paused)
                self.liveSpeed = self.waitingForArrival ? 0 : self.integrator.speed
                guard !self.waitingForArrival else { continue }
                guard self.phase == .walking, let next = self.path.coordinate(at: self.integrator.distance) else { continue }
                let reachedEnd = self.integrator.distance >= self.totalDistance
                let request = reachedEnd ? (self.destination ?? self.target(at: next)) : self.target(at: next)
                self.waitingForArrival = reachedEnd
                guard model.deviceSession.updateLocation(request) == .updated else {
                    if model.deviceSession.isReconnecting { self.suspendForReconnect(model.deviceSession); continue }
                    self.phase = .failed("The connection was interrupted. Reopen the app to recover the route."); return
                }
                self.distanceTravelled = self.integrator.distance
                self.currentCoordinate = next.coordinate
                // Arrival and persisted progress advance only on the accepted device callback.
            }
        }
    }
    private func suspendForReconnect(_ session: LocalDeviceSessionCoordinator) {
        guard phase == .walking || phase == .paused else { return }
        if !isReconnecting { wasPausedBeforeReconnect = phase == .paused }
        isReconnecting = true; phase = .paused; liveSpeed = 0; waitingForArrival = false
        publishActivity(force: true)
        integrator.reset(distance: acceptedDistance); distanceTravelled = acceptedDistance
        currentCoordinate = session.lastAcceptedLocation?.coordinate
    }
    private func target(at point: RouteCoordinate) -> LocationTarget {
        if distanceTravelled >= totalDistance, let destination { return destination }
        return LocationTarget(name: destination?.name ?? "Route", subtitle: mode.title, latitude: point.latitude, longitude: point.longitude, coordinateSource: routeCoordinateSource, countryCode: destination?.countryCode)
    }
    var activitySnapshot: RouteActivitySnapshot? {
        guard locksDestination, let destination else { return nil }
        let state: RouteActivitySnapshot.State = isReconnecting ? .reconnecting : phase == .arrived ? .arrived : phase == .paused ? .paused : .running
        return RouteActivitySnapshot(mode: mode, destination: destination.name, state: state,
            remainingSeconds: remainingDuration + max(0, distanceTravelled - acceptedDistance) / max(speedMetresPerSecond, 0.1),
            confirmedProgress: totalDistance > 0 ? acceptedDistance / totalDistance : 0)
    }
    func refreshActivity() { publishActivity(force: true) }
    private func publishActivity(force: Bool = false) {
        appModel?.deviceSession.updateRouteActivity(activitySnapshot, force: force)
    }
    private func checkpoint() {
        publishActivity()
        guard let route else { return }
        appModel?.updateMovementRecovery(route: route.coordinates, distance: acceptedDistance, paused: wasPausedBeforeReconnect ?? (phase == .paused), mode: mode, speed: speedMetresPerSecond)
    }
}

@MainActor @Observable
final class JoystickController {
    private(set) var isPresented = false
    private(set) var isStarting = false
    private(set) var coordinate: CLLocationCoordinate2D?
    private(set) var liveSpeed = 0.0
    var mode: MovementMode = .walking {
        didSet { requestedMaximumSpeed = min(mode.speedRange.upperBound, max(mode.speedRange.lowerBound, requestedMaximumSpeed)) }
    }
    private var requestedMaximumSpeed = 1.4
    var maximumSpeed: Double {
        get { requestedMaximumSpeed }
        set { if newValue.isFinite { requestedMaximumSpeed = min(mode.speedRange.upperBound, max(mode.speedRange.lowerBound, newValue)) } }
    }
    private(set) var heading = 0.0
    var inputX = 0.0
    var inputY = 0.0
    @ObservationIgnored private var movementTask: Task<Void, Never>?
    @ObservationIgnored private weak var appModel: AppModel?
    @ObservationIgnored private var coordinateSource: CoordinateSource? = .map
    @ObservationIgnored private var countryCode: String?
    @ObservationIgnored private var awaitingReconnect = false
    func start(at target: LocationTarget, using model: AppModel) async {
        self.appModel = model; coordinateSource = target.coordinateSource; countryCode = target.countryCode; coordinate = target.coordinate; isPresented = true; isStarting = true
        await model.startJoystickLocationSession(at: target)
        if case .active = model.deviceSession.phase { begin() }
    }
    func handle(_ phase: DeviceSessionPhase, session: LocalDeviceSessionCoordinator) {
        switch phase {
        case .active(let accepted):
            if isStarting { begin() }
            if awaitingReconnect { coordinate = accepted.coordinate; awaitingReconnect = false }
        case .discovering, .connecting, .openingLocalDevVPN:
            if session.isReconnecting { awaitingReconnect = true; inputX = 0; inputY = 0; liveSpeed = 0; coordinate = session.lastAcceptedLocation?.coordinate }
        case .idle, .failed: close()
        case .stopping: movementTask?.cancel(); liveSpeed = 0; inputX = 0; inputY = 0
        default: break
        }
    }
#if DEBUG
    func loadUITestJoystick(at target: LocationTarget) {
        guard ProcessInfo.processInfo.arguments.contains("--ui-testing") else { return }
        coordinate = target.coordinate; isPresented = true; isStarting = false
    }
#endif
    func close() { movementTask?.cancel(); movementTask = nil; isPresented = false; isStarting = false; inputX = 0; inputY = 0; liveSpeed = 0 }
    private func begin() {
        guard isStarting else { return }; isStarting = false
        movementTask = Task { @MainActor [weak self] in
            let clock = ContinuousClock(); var previous = clock.now
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
                guard let self, let coordinate = self.coordinate, let model = self.appModel else { return }
                let now = clock.now; let delta = previous.duration(to: now).components; previous = now
                let elapsed = min(0.5, max(0, Double(delta.seconds) + Double(delta.attoseconds) / 1e18))
                if model.deviceSession.isReconnecting { self.liveSpeed = 0; continue }
                let magnitude = min(1, hypot(self.inputX, self.inputY))
                self.liveSpeed = magnitude < 0.05 ? 0 : self.maximumSpeed * magnitude * magnitude
                guard self.liveSpeed > 0 else { continue }
                self.heading = atan2(self.inputX, -self.inputY)
                let next = RouteCoordinate(coordinate).moved(metres: self.liveSpeed * elapsed, bearing: self.heading)
                let target = LocationTarget(name: "Joystick Location", subtitle: "Manual movement", latitude: next.latitude, longitude: next.longitude, coordinateSource: self.coordinateSource, countryCode: self.countryCode)
                guard model.deviceSession.updateLocation(target) == .updated else { self.close(); return }
                self.coordinate = next.coordinate
            }
        }
    }
}
