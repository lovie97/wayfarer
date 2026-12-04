import CoreLocation

enum CoordinateSource: String, Codable, Sendable {
    case map, manual, imported
}

struct LocationTarget: Codable, Hashable, Identifiable, Sendable {
    let name: String
    let subtitle: String
    let latitude: Double
    let longitude: Double
    let coordinateSource: CoordinateSource?
    let countryCode: String?

    init(name: String, subtitle: String, latitude: Double, longitude: Double, coordinateSource: CoordinateSource? = .map, countryCode: String? = nil) {
        self.name = name
        self.subtitle = subtitle
        self.latitude = latitude
        self.longitude = longitude
        self.coordinateSource = coordinateSource
        self.countryCode = countryCode?.uppercased()
    }

    var id: String {
        "\(latitude.bitPattern)-\(longitude.bitPattern)"
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
