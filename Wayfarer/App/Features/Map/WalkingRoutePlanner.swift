import CoreLocation
import MapKit
import Observation

extension RouteCoordinate {
    init(_ coordinate: CLLocationCoordinate2D) { self.init(latitude: coordinate.latitude, longitude: coordinate.longitude) }
    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
}

struct RoutePlan: Identifiable {
    enum Source: String, Codable { case directions, manual, freehand, gpx, recovery }
    let id = UUID()
    let coordinates: [RouteCoordinate]
    let destination: LocationTarget
    let source: Source
    var path: MotionPath { MotionPath(points: coordinates) }
    var distance: Double { path.length }
    var polyline: MKPolyline { MKPolyline(coordinates: coordinates.map(\.coordinate), count: coordinates.count) }
}

@MainActor @Observable
final class WalkingRoutePlanner {
    private(set) var route: RoutePlan?
    private(set) var destination: LocationTarget?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    var mode: MovementMode = .walking
    @ObservationIgnored private var directions: MKDirections?

    func preview(to target: LocationTarget, from source: LocationTarget? = nil) async -> RoutePlan? {
        directions?.cancel()
        route = nil; destination = target; errorMessage = nil; isLoading = true
        let request = MKDirections.Request()
        if let source { request.source = MKMapItem(location: CLLocation(latitude: source.latitude, longitude: source.longitude), address: nil) }
        else { request.source = .forCurrentLocation() }
        request.destination = MKMapItem(location: CLLocation(latitude: target.latitude, longitude: target.longitude), address: nil)
        switch mode { case .walking: request.transportType = .walking; case .driving: request.transportType = .automobile; case .cycling: request.transportType = .cycling }
        request.requestsAlternateRoutes = false
        let calculation = MKDirections(request: request)
        directions = calculation
        defer { if directions === calculation { directions = nil; isLoading = false } }
        do {
            let response = try await calculation.calculate()
            guard directions === calculation else { return nil }
            guard let result = response.routes.first else { errorMessage = "No route is available. Try drawing a manual route."; return nil }
            let points = result.polyline.points()
            let coordinates = (0..<result.polyline.pointCount).map { RouteCoordinate(points[$0].coordinate) }
            return install(coordinates: coordinates, destination: target, source: .directions)
        } catch is CancellationError { return nil }
        catch {
            guard directions === calculation else { return nil }
            errorMessage = "Directions are unavailable for this route. Check your connection, choose another movement mode, or draw a manual route."
            return nil
        }
    }

    @discardableResult
    func install(coordinates: [RouteCoordinate], destination: LocationTarget, source: RoutePlan.Source) -> RoutePlan? {
        let clean = MotionPath(points: coordinates).points
        guard clean.count >= 2 else { errorMessage = "Add at least two different route points."; return nil }
        let plan = RoutePlan(coordinates: clean, destination: destination, source: source)
        route = plan; self.destination = destination; errorMessage = nil
        return plan
    }
    func clear() { directions?.cancel(); directions = nil; route = nil; destination = nil; isLoading = false; errorMessage = nil }
}
