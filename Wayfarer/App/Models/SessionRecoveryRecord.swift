import Foundation

struct SessionRecoveryRecord: Codable, Equatable {
    enum Kind: String, Codable { case fixedLocation, walkingRoute, joystick }
    var kind: Kind
    var lastReportedLocation: LocationTarget
    var destination: LocationTarget?
    var walkingPaceMetresPerSecond: Double?
    let startedAt: Date
    var updatedAt: Date
    var mode: MovementMode?
    var routeCoordinates: [RouteCoordinate]?
    var travelledDistance: Double?
    var isPaused: Bool?
    var speedMetresPerSecond: Double?

    var isWalkingRoute: Bool { kind == .walkingRoute && destination != nil }
    var movementMode: MovementMode { mode ?? .walking }
    var resumeTitle: String {
        if kind == .joystick { return "Resume Joystick" }
        guard isWalkingRoute else { return "Resume Location" }
        switch movementMode { case .walking: return "Resume Walking"; case .driving: return "Resume Driving"; case .cycling: return "Resume Cycling" }
    }
    static func fixed(at target: LocationTarget) -> Self {
        Self(kind: .fixedLocation, lastReportedLocation: target, startedAt: .now, updatedAt: .now)
    }
    static func walking(from start: LocationTarget, to destination: LocationTarget, paceMetresPerSecond: Double) -> Self {
        Self(kind: .walkingRoute, lastReportedLocation: start, destination: destination, walkingPaceMetresPerSecond: paceMetresPerSecond, startedAt: .now, updatedAt: .now, mode: .walking, speedMetresPerSecond: paceMetresPerSecond)
    }
}
