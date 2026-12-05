import Foundation

enum RouteUnits: String, Codable, CaseIterable, Identifiable {
    case miles, kilometres
    var id: Self { self }
    var title: String { self == .miles ? "Miles" : "Kilometres" }
    private var displayLocale: Locale {
        let language = UserDefaults.standard.string(forKey: "wayfarer.language") ?? "system"
        return language == "system" ? .current : Locale(identifier: language)
    }
    var speedSymbol: String { self == .miles ? "mph" : "km/h" }
    static var regionalDefault: Self { Locale.current.measurementSystem == .metric ? .kilometres : .miles }
    func displaySpeed(_ metresPerSecond: Double) -> Double { metresPerSecond * (self == .miles ? 2.2369362921 : 3.6) }
    func metresPerSecond(_ displayed: Double) -> Double { displayed / (self == .miles ? 2.2369362921 : 3.6) }
    func speedString(_ metresPerSecond: Double) -> String { "\(displaySpeed(metresPerSecond).formatted(.number.locale(displayLocale).precision(.fractionLength(1)))) \(speedSymbol)" }
    func distanceString(_ metres: Double) -> String {
        let distance = max(0, metres.isFinite ? metres : 0)
        if self == .miles {
            if distance < 402.336 { return "\((distance / 0.9144).formatted(.number.locale(displayLocale).precision(.fractionLength(0)))) yd" }
            return "\((distance / 1609.344).formatted(.number.locale(displayLocale).precision(.fractionLength(1)))) mi"
        }
        if distance < 1000 { return "\(distance.formatted(.number.locale(displayLocale).precision(.fractionLength(0)))) m" }
        return "\((distance / 1000).formatted(.number.locale(displayLocale).precision(.fractionLength(1)))) km"
    }
}

enum LocationCompatibility: String, Codable, CaseIterable, Identifiable {
    case off, automatic, force
    var id: Self { self }
    var title: String {
        switch self { case .off: "Off"; case .automatic: "Automatic"; case .force: "Force Correction" }
    }

    /// Maps in mainland China may return GCJ-02 map coordinates. Convert only
    /// at the outgoing device boundary; never mutate the stored/map coordinate.
    func deviceTarget(_ target: LocationTarget) -> LocationTarget {
        guard self != .off, Self.inMainlandBounds(target.latitude, target.longitude) else { return target }
        if self == .automatic && (target.coordinateSource != .map || target.countryCode != "CN") { return target }
        let corrected = Self.gcjToWGS(latitude: target.latitude, longitude: target.longitude)
        return LocationTarget(name: target.name, subtitle: target.subtitle, latitude: corrected.0, longitude: corrected.1, coordinateSource: target.coordinateSource, countryCode: target.countryCode)
    }

    static func inMainlandBounds(_ latitude: Double, _ longitude: Double) -> Bool {
        // This is only the mathematical transform domain. Automatic additionally
        // requires an explicit CN country code supplied by the map provider.
        (0.8293...55.8271).contains(latitude) && (72.004...137.8347).contains(longitude)
    }

    private static func gcjToWGS(latitude: Double, longitude: Double) -> (Double, Double) {
        var lat = latitude, lon = longitude
        for _ in 0..<5 {
            let shifted = wgsToGCJ(latitude: lat, longitude: lon)
            let dLat = shifted.0 - latitude, dLon = shifted.1 - longitude
            lat -= dLat; lon -= dLon
            if abs(dLat) + abs(dLon) < 0.00000001 { break }
        }
        return (lat, lon)
    }

    private static func wgsToGCJ(latitude: Double, longitude: Double) -> (Double, Double) {
        let x = longitude - 105, y = latitude - 35
        var dLat = -100 + 2*x + 3*y + 0.2*y*y + 0.1*x*y + 0.2*sqrt(abs(x))
        dLat += (20*sin(6*x*Double.pi) + 20*sin(2*x*Double.pi))*2/3
        dLat += (20*sin(y*Double.pi) + 40*sin(y/3*Double.pi))*2/3
        dLat += (160*sin(y/12*Double.pi) + 320*sin(y*Double.pi/30))*2/3
        var dLon = 300 + x + 2*y + 0.1*x*x + 0.1*x*y + 0.1*sqrt(abs(x))
        dLon += (20*sin(6*x*Double.pi) + 20*sin(2*x*Double.pi))*2/3
        dLon += (20*sin(x*Double.pi) + 40*sin(x/3*Double.pi))*2/3
        dLon += (150*sin(x/12*Double.pi) + 300*sin(x/30*Double.pi))*2/3
        let rad = latitude / 180 * Double.pi
        let magic = 1 - 0.00669342162296594323 * pow(sin(rad), 2)
        dLat = dLat * 180 / ((6378245.0 * (1 - 0.00669342162296594323)) / (magic * sqrt(magic)) * Double.pi)
        dLon = dLon * 180 / (6378245.0 / sqrt(magic) * cos(rad) * Double.pi)
        return (latitude + dLat, longitude + dLon)
    }
}

struct BackupPreferences: Codable {
    var appearance: AppAppearance
    var mapStyle: MapDisplayStyle
    var routeUnits: RouteUnits
    var locationCompatibility: LocationCompatibility
    var walkingSpeed: Double
    var cyclingSpeed: Double
    var drivingSpeed: Double
}

struct WayfarerBackup: Codable {
    let format: String
    let version: Int
    let createdAt: Date
    let favourites: [LocationTarget]
    let history: [LocationTarget]
    let preferences: BackupPreferences
    let savedRoutes: [SavedRoute]?

    init(favourites: [LocationTarget], history: [LocationTarget], savedRoutes: [SavedRoute] = [], preferences: BackupPreferences) {
        format = "app.wayfarer.backup"
        version = 2
        createdAt = Date()
        self.favourites = favourites
        self.history = Array(history.prefix(30))
        self.preferences = preferences
        self.savedRoutes = savedRoutes
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    static func decode(_ data: Data) throws -> Self {
        guard data.count <= 8_000_000 else { throw BackupError.tooLarge }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup: Self
        do { backup = try decoder.decode(Self.self, from: data) }
        catch { throw BackupError.invalid }
        guard backup.format == "app.wayfarer.backup", (1...2).contains(backup.version) else { throw BackupError.unsupported }
        guard backup.favourites.count <= 10_000, backup.history.count <= 30 else { throw BackupError.invalid }
        for locations in [backup.favourites, backup.history] {
            guard Set(locations.map(\.id)).count == locations.count else { throw BackupError.invalid }
            guard locations.allSatisfy({ $0.latitude.isFinite && $0.longitude.isFinite && (-90...90).contains($0.latitude) && (-180...180).contains($0.longitude) && $0.name.count <= 1000 && $0.subtitle.count <= 4000 }) else { throw BackupError.invalid }
        }
        guard (backup.version == 1 || backup.savedRoutes != nil), SavedRouteLibrary.isValid(backup.savedRoutes ?? []) else { throw BackupError.invalid }
        let p = backup.preferences
        guard (0.2...4).contains(p.walkingSpeed), (0.5...25).contains(p.cyclingSpeed), (0.5...70).contains(p.drivingSpeed) else { throw BackupError.invalid }
        return backup
    }
}

enum BackupError: LocalizedError {
    case tooLarge, invalid, unsupported, activeSession
    var errorDescription: String? {
        switch self {
        case .tooLarge: "The backup exceeds the 8 MB limit."
        case .invalid: "This backup contains invalid or incomplete data. No data was changed."
        case .unsupported: "This is not a supported Wayfarer backup version."
        case .activeSession: "Stop and restore the active location before restoring a backup or resetting the app."
        }
    }
}
