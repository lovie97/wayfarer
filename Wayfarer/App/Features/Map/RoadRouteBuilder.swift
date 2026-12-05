import MapKit

@MainActor final class RoadRouteBuilder {
    typealias Leg = (RouteCoordinate, RouteCoordinate, MovementMode) async throws -> [RouteCoordinate]
    private var calculation: MKDirections?
    private let customLeg: Leg?
    init(leg: Leg? = nil) { customLeg = leg }
    func cancel() { calculation?.cancel(); calculation = nil }
    func build(points: [RouteCoordinate], mode: MovementMode, freehand: Bool) async throws -> [RouteCoordinate] {
        let anchors = RouteAnchorPolicy.anchors(points, freehand: freehand)
        guard anchors.count >= 2, anchors.count <= 12, anchors.allSatisfy(\.isValid) else { throw RouteBuildError.waypoints }
        var result: [RouteCoordinate] = []
        for (from, to) in zip(anchors, anchors.dropFirst()) {
            try Task.checkCancellation()
            let leg: [RouteCoordinate]
            if let customLeg { leg = try await customLeg(from, to, mode) }
            else { leg = try await calculate(from: from, to: to, mode: mode) }
            try Task.checkCancellation()
            guard leg.count >= 2, leg.allSatisfy(\.isValid) else { throw RouteBuildError.unavailable }
            result += leg
            guard result.count <= 10_000 else { throw RouteBuildError.tooLong }
        }
        let clean = MotionPath(points: result).points
        guard clean.count >= 2 else { throw RouteBuildError.unavailable }
        return clean
    }
    private func calculate(from: RouteCoordinate, to: RouteCoordinate, mode: MovementMode) async throws -> [RouteCoordinate] {
        let request = MKDirections.Request()
        request.source = MKMapItem(location: CLLocation(latitude: from.latitude, longitude: from.longitude), address: nil)
        request.destination = MKMapItem(location: CLLocation(latitude: to.latitude, longitude: to.longitude), address: nil)
        switch mode { case .walking: request.transportType = .walking; case .driving: request.transportType = .automobile; case .cycling: request.transportType = .cycling }
        let directions = MKDirections(request: request)
        calculation = directions
        defer { if calculation === directions { calculation = nil } }
        let response = try await directions.calculate()
        guard let route = response.routes.first else { throw RouteBuildError.unavailable }
        return (0..<route.polyline.pointCount).map { RouteCoordinate(route.polyline.points()[$0].coordinate) }
    }
}
enum RouteBuildError: LocalizedError {
    case waypoints, unavailable, tooLong
    var errorDescription: String? {
        switch self {
        case .waypoints: "Use 2–12 waypoints for a road route, or turn off Follow roads."
        case .unavailable: "A road route is unavailable. Move a waypoint or turn off Follow roads."
        case .tooLong: "This route has too many points. Use a shorter route."
        }
    }
}
