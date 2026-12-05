import Foundation

struct SavedRoute: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String
    let coordinates: [RouteCoordinate]
    let destination: LocationTarget
    let source: RoutePlan.Source
    let mode: MovementMode
    let speedMetresPerSecond: Double

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.count <= 120
            && (2...10_000).contains(coordinates.count) && coordinates.allSatisfy(\.isValid)
            && MotionPath(points: coordinates).points.count >= 2
            && RouteCoordinate(destination.coordinate).isValid
            && destination.name.count <= 1000 && destination.subtitle.count <= 4000
            && speedMetresPerSecond.isFinite && mode.speedRange.contains(speedMetresPerSecond)
    }
}

enum SavedRouteLibrary {
    static let key = "savedRoutes"
    static func isValid(_ routes: [SavedRoute]) -> Bool {
        routes.count <= 100 && Set(routes.map(\.id)).count == routes.count
            && routes.reduce(0, { $0 + $1.coordinates.count }) <= 50_000
            && routes.allSatisfy(\.isValid)
    }
    static func load(from preferences: UserDefaults) -> [SavedRoute] {
        guard let data = preferences.data(forKey: key), data.count <= 4_000_000,
              let routes = try? JSONDecoder().decode([SavedRoute].self, from: data), isValid(routes) else { return [] }
        return routes
    }
}

enum SavedRouteError: LocalizedError {
    case invalid, limit
    var errorDescription: String? {
        switch self {
        case .invalid: "This route could not be saved. Check its name, points and speed."
        case .limit: "Your route library is full. Remove a saved route before adding another."
        }
    }
}
