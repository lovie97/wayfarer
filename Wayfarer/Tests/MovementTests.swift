import XCTest
@testable import Wayfarer

final class MovementTests: XCTestCase {
    let points = [RouteCoordinate(latitude: 51, longitude: 0), RouteCoordinate(latitude: 51.001, longitude: 0), RouteCoordinate(latitude: 51.001, longitude: 0.002)]
    func testAntimeridianUsesShortPath() {
        let path = MotionPath(points: [RouteCoordinate(latitude: 0, longitude: 179.999), RouteCoordinate(latitude: 0, longitude: -179.999)])
        XCTAssertLessThan(path.length, 230)
        XCTAssertEqual(abs(path.coordinate(at: path.length / 2)!.longitude), 180, accuracy: 0.0001)
    }
    func testPauseAndSuspensionDoNotJump() {
        let path = MotionPath(points: points)
        var motion = MotionIntegrator()
        motion.advance(elapsed: 0.2, path: path, mode: .walking, targetSpeed: 1.5, paused: false)
        XCTAssertEqual(motion.distance, 0.3, accuracy: 0.0001)
        motion.advance(elapsed: 100, path: path, mode: .walking, targetSpeed: 1.5, paused: false)
        XCTAssertLessThan(motion.distance, 2)
        let before = motion.distance
        motion.advance(elapsed: 0.2, path: path, mode: .walking, targetSpeed: 1.5, paused: true)
        XCTAssertEqual(motion.distance, before)
        XCTAssertEqual(motion.speed, 0)
    }
    func testRecoveredPointAndReverse() {
        let path = MotionPath(points: points)
        XCTAssertEqual(path.closestDistance(to: path.coordinate(at: 75)!, near: 70), 75, accuracy: 0.01)
        XCTAssertEqual(path.reversedBack(from: 50).last, points.first)
    }
    func testDrivingAcceleration() {
        var driving = MotionIntegrator()
        driving.advance(elapsed: 0.2, path: MotionPath(points: points), mode: .driving, targetSpeed: 15, paused: false)
        XCTAssertGreaterThan(driving.speed, 0)
        XCTAssertLessThan(driving.speed, 1)
    }
    func testGPXRoundTripAndNamespacedRoute() throws {
        let data = try GPXCodec.encode(points, name: "Test & <route>")
        XCTAssertEqual(try GPXCodec.decode(data), points)
        XCTAssertTrue(String(data: data, encoding: .utf8)!.contains("&amp; &lt;route&gt;"))
        let xml = "<g:gpx xmlns:g='http://www.topografix.com/GPX/1/1'><g:rte><g:rtept lat='1' lon='2'/><g:rtept lat='1.1' lon='2'/></g:rte></g:gpx>"
        XCTAssertEqual(try GPXCodec.decode(Data(xml.utf8)).count, 2)
    }
    func testGPXRejectsEncodedDoctypeAndSanitizesXMLName() throws {
        let declaration = "<!DOCTYPE gpx [<!ENTITY a 'expanded'>]><gpx/>"
        XCTAssertThrowsError(try GPXCodec.decode(declaration.data(using: .utf16)!))
        let latin = "<?xml version='1.0' encoding='ISO-8859-1'?><!DOCTYPE gpx [<!ENTITY a 'é'>]><gpx/>"
        XCTAssertThrowsError(try GPXCodec.decode(latin.data(using: .isoLatin1)!))
        let output = try GPXCodec.encode(points, name: "Name\u{0000} with control")
        XCTAssertEqual(try GPXCodec.decode(output), points)
    }
    func testGPXRejectsUnsafeAndDisconnectedInput() {
        let documents = [
            "<!DOCTYPE gpx [<!ENTITY a 'expanded'>]><gpx><rte><rtept lat='1' lon='2'/><rtept lat='2' lon='2'/></rte></gpx>",
            "<gpx><rte><rtept lat='NaN' lon='0'/><rtept lat='1' lon='1'/></rte></gpx>",
            "<wrong><rte><rtept lat='1' lon='1'/><rtept lat='2' lon='2'/></rte></wrong>",
            "<gpx><rte><extensions><rtept lat='1' lon='1'/></extensions></rte></gpx>",
            "<gpx><trk><trkseg><trkpt lat='1' lon='2'/><trkpt lat='1.1' lon='2'/></trkseg><trkseg><trkpt lat='2' lon='2'/></trkseg></trk></gpx>"
        ]
        for document in documents { XCTAssertThrowsError(try GPXCodec.decode(Data(document.utf8))) }
    }
}
