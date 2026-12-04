import Foundation

enum MovementMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case walking, driving, cycling
    var id: Self { self }
    var title: String { switch self { case .walking: "Walking"; case .driving: "Driving"; case .cycling: "Cycling" } }
    var symbol: String { switch self { case .walking: "figure.walk"; case .driving: "car.fill"; case .cycling: "bicycle" } }
    var startTitle: String { switch self { case .walking: "Start Walking"; case .driving: "Start Driving"; case .cycling: "Start Cycling" } }
    var returnTitle: String { switch self { case .walking: "Walk Route Back"; case .driving: "Drive Route Back"; case .cycling: "Ride Route Back" } }
    var speedRange: ClosedRange<Double> { switch self { case .walking: 0.2...4; case .cycling: 0.5...25; case .driving: 0.5...70 } }
}

struct RouteCoordinate: Codable, Hashable, Sendable {
    var latitude: Double
    var longitude: Double
    var isValid: Bool { latitude.isFinite && longitude.isFinite && (-90...90).contains(latitude) && (-180...180).contains(longitude) }

    func distance(to other: Self) -> Double {
        let a = latitude * .pi / 180, b = other.latitude * .pi / 180
        let dLat = b - a, dLon = (other.longitude - longitude) * .pi / 180
        let h = pow(sin(dLat / 2), 2) + cos(a) * cos(b) * pow(sin(dLon / 2), 2)
        return 6_371_008.8 * 2 * atan2(sqrt(max(0, h)), sqrt(max(0, 1 - min(h, 1))))
    }

    func bearing(to other: Self) -> Double {
        let a = latitude * .pi / 180, b = other.latitude * .pi / 180
        let d = (other.longitude - longitude) * .pi / 180
        return atan2(sin(d) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(d))
    }

    func moved(metres: Double, bearing: Double) -> Self {
        let a = latitude * .pi / 180, b = longitude * .pi / 180, d = metres / 6_371_008.8
        let lat = asin(min(1, max(-1, sin(a) * cos(d) + cos(a) * sin(d) * cos(bearing))))
        let lon = b + atan2(sin(bearing) * sin(d) * cos(a), cos(d) - sin(a) * sin(lat))
        return Self(latitude: lat * 180 / .pi, longitude: ((lon * 180 / .pi + 540).truncatingRemainder(dividingBy: 360)) - 180)
    }
}

struct MotionPath: Sendable {
    let points: [RouteCoordinate]
    let distances: [Double]
    let turns: [(distance: Double, radians: Double)]
    var length: Double { distances.last ?? 0 }

    init(points: [RouteCoordinate]) {
        var clean: [RouteCoordinate] = []
        for point in points where point.isValid {
            if clean.last.map({ $0.distance(to: point) > 0.1 }) ?? true { clean.append(point) }
        }
        self.points = clean
        var accumulated = [Double]()
        var total = 0.0
        for index in clean.indices {
            if index > 0 { total += clean[index - 1].distance(to: clean[index]) }
            accumulated.append(total)
        }
        self.distances = accumulated
        var bends: [(Double, Double)] = []
        if clean.count > 2 {
            for index in 1..<(clean.count - 1) {
                let incoming = clean[index - 1].bearing(to: clean[index])
                let outgoing = clean[index].bearing(to: clean[index + 1])
                let change = abs(atan2(sin(outgoing - incoming), cos(outgoing - incoming)))
                if change > .pi / 9 { bends.append((accumulated[index], change)) }
            }
        }
        self.turns = bends
    }

    func upperIndex(at distance: Double) -> Int {
        guard !points.isEmpty else { return 0 }
        var low = 0, high = distances.count - 1
        while low < high {
            let mid = (low + high) / 2
            if distances[mid] < distance { low = mid + 1 } else { high = mid }
        }
        return low
    }

    func coordinate(at distance: Double) -> RouteCoordinate? {
        guard let first = points.first else { return nil }
        if distance <= 0 { return first }
        if distance >= length { return points.last }
        let upper = upperIndex(at: distance), lower = max(upper - 1, 0)
        return points[lower].moved(metres: distance - distances[lower], bearing: points[lower].bearing(to: points[upper]))
    }

    /// Projects an accepted coordinate onto the route, preferring progress near the saved checkpoint.
    func closestDistance(to point: RouteCoordinate, near hint: Double = 0) -> Double {
        guard points.count > 1 else { return 0 }
        var bestDistance = 0.0, bestScore = Double.infinity
        for index in 1..<points.count {
            let start = points[index - 1], end = points[index]
            let length = distances[index] - distances[index - 1]
            let relative = start.distance(to: point)
            let angle = start.bearing(to: point) - start.bearing(to: end)
            let along = min(length, max(0, relative * cos(angle)))
            let candidate = start.moved(metres: along, bearing: start.bearing(to: end))
            let progress = distances[index - 1] + along
            let score = candidate.distance(to: point) + min(abs(progress - hint), 1_000_000) * 0.000001
            if score < bestScore { bestScore = score; bestDistance = progress }
        }
        return bestDistance
    }

    func remaining(from distance: Double) -> [RouteCoordinate] {
        guard let current = coordinate(at: distance) else { return [] }
        return [current] + points.dropFirst(upperIndex(at: distance))
    }

    func reversedBack(from distance: Double) -> [RouteCoordinate] {
        guard let current = coordinate(at: distance) else { return [] }
        return [current] + points.prefix(upperIndex(at: distance)).reversed()
    }
}

/// Elapsed time is bounded so a suspended process never catches up by teleporting.
struct MotionIntegrator {
    private(set) var distance: Double = 0
    private(set) var speed: Double = 0
    private var pausedUntil = 0.0
    private var clock = 0.0
    private var completedStops: Set<Int> = []

    mutating func reset(distance: Double = 0) {
        self = MotionIntegrator()
        self.distance = max(0, distance)
    }

    mutating func advance(elapsed: Double, path: MotionPath, mode: MovementMode, targetSpeed: Double, paused: Bool) {
        guard !paused, elapsed.isFinite, elapsed > 0, targetSpeed.isFinite, targetSpeed > 0 else { speed = 0; return }
        let dt = min(elapsed, 0.5)
        clock += dt
        guard clock >= pausedUntil, distance < path.length else { speed = 0; return }
        var desired = min(max(targetSpeed, mode.speedRange.lowerBound), mode.speedRange.upperBound)
        if mode != .walking {
            let braking = mode == .driving ? 2.5 : 1.2
            desired = min(desired, max(0.4, sqrt(2 * braking * max(path.length - distance, 0))))
            for (index, turn) in path.turns.enumerated() where turn.distance >= distance && turn.distance - distance < max(15, speed * speed / (2 * braking) + 5) {
                if mode == .driving && turn.radians > .pi / 2.5 && !completedStops.contains(index) {
                    desired = min(desired, max(0.5, sqrt(2 * braking * max(turn.distance - distance, 0))))
                    if turn.distance - distance < 0.8 {
                        completedStops.insert(index)
                        pausedUntil = clock + 1.5
                        speed = 0
                        return
                    }
                } else {
                    desired = min(desired, mode == .driving ? max(2, targetSpeed * (1 - min(turn.radians / .pi, 0.8))) : max(1.5, targetSpeed * 0.6))
                }
            }
            let acceleration = desired < speed ? braking : (mode == .driving ? 1.8 : 0.8)
            speed += min(abs(desired - speed), acceleration * dt) * (desired >= speed ? 1 : -1)
        } else { speed = desired }
        distance = min(path.length, distance + speed * dt)
        if path.length - distance < 0.05 { distance = path.length; speed = 0 }
    }
}
