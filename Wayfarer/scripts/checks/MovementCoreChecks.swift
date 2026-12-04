import Foundation

@main struct MovementCoreChecks {
    static func main() throws {
        var passed = 0
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            precondition(condition(), message); passed += 1
        }
        func rejects(_ text: String, _ expected: GPXError) {
            do { _ = try GPXCodec.decode(Data(text.utf8)); preconditionFailure("Accepted invalid GPX") }
            catch { check(error.localizedDescription == expected.localizedDescription, "Unexpected GPX error: \(error)") }
        }
        let start = RouteCoordinate(latitude: 0, longitude: 179.999)
        let end = RouteCoordinate(latitude: 0, longitude: -179.999)
        let crossing = MotionPath(points: [start, end])
        check(crossing.length < 230, "Date line took the long route")
        check(abs(abs(crossing.coordinate(at: crossing.length / 2)!.longitude) - 180) < 0.0001, "Bad date line interpolation")
        let points = [RouteCoordinate(latitude: 51, longitude: 0), RouteCoordinate(latitude: 51.001, longitude: 0), RouteCoordinate(latitude: 51.001, longitude: 0.002)]
        let path = MotionPath(points: points)
        check(path.length > 200, "Route distance")
        check(MotionPath(points: [points[0], points[0], points[1]]).points.count == 2, "Duplicate cleanup")
        check(abs(path.closestDistance(to: path.coordinate(at: 75)!, near: 70) - 75) < 0.01, "Accepted-point recovery")
        check(path.reversedBack(from: 50).last == points.first, "Reverse route endpoint")
        var motion = MotionIntegrator()
        motion.advance(elapsed: 0.2, path: path, mode: .walking, targetSpeed: 1.5, paused: false)
        check(abs(motion.distance - 0.3) < 0.00001, "Walking integration")
        motion.advance(elapsed: 100, path: path, mode: .walking, targetSpeed: 1.5, paused: false)
        check(motion.distance < 2, "Suspend must not teleport")
        let distance = motion.distance
        motion.advance(elapsed: 0.2, path: path, mode: .walking, targetSpeed: 1.5, paused: true)
        check(motion.distance == distance && motion.speed == 0, "Pause moved route")
        var driving = MotionIntegrator()
        driving.advance(elapsed: 0.2, path: path, mode: .driving, targetSpeed: 15, paused: false)
        check(driving.speed < 1 && driving.speed > 0, "Driving must accelerate")
        let data = try GPXCodec.encode(points, name: "Test & <route>")
        let decoded = try GPXCodec.decode(data)
        check(decoded == points, "GPX round trip")
        check(String(data: data, encoding: .utf8)!.contains("&amp; &lt;route&gt;"), "GPX name escaping")
        let namespaces = "<g:gpx xmlns:g='http://www.topografix.com/GPX/1/1'><g:rte><g:rtept lat='1' lon='2'/><g:rtept lat='1.1' lon='2'/></g:rte></g:gpx>"
        let namespacedPoints = try GPXCodec.decode(Data(namespaces.utf8))
        check(namespacedPoints.count == 2, "Namespaced GPX")
        rejects("<gpx><trk><trkseg><trkpt lat='1' lon='2'/><trkpt lat='1.1' lon='2'/></trkseg><trkseg><trkpt lat='2' lon='2'/></trkseg></trk></gpx>", .disconnectedSegments)
        rejects("<gpx><rte><rtept lat='NaN' lon='0'/><rtept lat='1' lon='1'/></rte></gpx>", .invalidCoordinate)
        rejects("<wrong><rte><rtept lat='1' lon='1'/><rtept lat='2' lon='2'/></rte></wrong>", .invalidDocument)
        rejects("<gpx><rte><extensions><rtept lat='1' lon='1'/></extensions></rte></gpx>", .invalidDocument)
        rejects("<!DOCTYPE gpx [<!ENTITY a 'expanded'>]><gpx><rte><rtept lat='1' lon='2'/><rtept lat='2' lon='2'/></rte></gpx>", .invalidDocument)
        rejects("<gpx><rte><rtept lat='1' lon='2'/><rtept lat='1' lon='2'/></rte></gpx>", .tooFewPoints)
        print("Passed \(passed) movement/GPX checks")
    }
}
