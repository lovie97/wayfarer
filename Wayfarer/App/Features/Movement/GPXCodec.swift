import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

enum GPXError: LocalizedError {
    case tooLarge, invalidDocument, invalidCoordinate, disconnectedSegments, tooFewPoints, tooManyPoints
    var errorDescription: String? {
        switch self {
        case .tooLarge: "This GPX file exceeds the 10 MB limit."
        case .invalidDocument: "This file is not a valid GPX document."
        case .invalidCoordinate: "The GPX file contains an invalid latitude or longitude."
        case .disconnectedSegments: "Import one continuous GPX track or route. Separate segments cannot be joined automatically."
        case .tooFewPoints: "The route needs at least two different points."
        case .tooManyPoints: "This GPX file contains more than 100,000 points."
        }
    }
}

enum GPXCodec {
    static func decode(_ data: Data) throws -> [RouteCoordinate] {
        guard data.count <= 10 * 1_024 * 1_024 else { throw GPXError.tooLarge }
        // XML markup is ASCII in UTF-8 and becomes ASCII after removing NUL
        // bytes in UTF-16/32. Scan before XMLParser can expand a DTD entity.
        let declarationScan = String(decoding: data.filter { $0 != 0 }, as: UTF8.self)
        guard declarationScan.range(of: "<!DOCTYPE", options: .caseInsensitive) == nil,
              declarationScan.range(of: "<!ENTITY", options: .caseInsensitive) == nil else { throw GPXError.invalidDocument }
        let delegate = GPXReader()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.shouldProcessNamespaces = true
        parser.delegate = delegate
        let parsed = parser.parse()
        if let error = delegate.failure { throw error }
        guard parsed, delegate.isGPX else { throw GPXError.invalidDocument }
        let segments = delegate.segments.filter { !$0.isEmpty }
        guard segments.count <= 1 else { throw GPXError.disconnectedSegments }
        let clean = MotionPath(points: segments.first ?? []).points
        guard clean.count >= 2 else { throw GPXError.tooFewPoints }
        return clean
    }

    static func encode(_ coordinates: [RouteCoordinate], name: String) throws -> Data {
        guard coordinates.allSatisfy(\.isValid) else { throw GPXError.invalidCoordinate }
        guard coordinates.count <= 100_000 else { throw GPXError.tooManyPoints }
        let points = MotionPath(points: coordinates).points
        guard points.count >= 2 else { throw GPXError.tooFewPoints }
        let xmlName = String(String.UnicodeScalarView(name.unicodeScalars.filter {
            $0.value == 9 || $0.value == 10 || $0.value == 13 || (0x20...0xD7FF).contains($0.value)
                || (0xE000...0xFFFD).contains($0.value) || (0x10000...0x10FFFF).contains($0.value)
        }))
        let escaped = xmlName.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;").replacingOccurrences(of: "'", with: "&apos;")
        let body = points.map { "<trkpt lat=\"\($0.latitude)\" lon=\"\($0.longitude)\"/>" }.joined(separator: "\n")
        return Data("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<gpx version=\"1.1\" creator=\"Wayfarer\" xmlns=\"http://www.topografix.com/GPX/1/1\"><trk><name>\(escaped)</name><trkseg>\n\(body)\n</trkseg></trk></gpx>".utf8)
    }
}

private final class GPXReader: NSObject, XMLParserDelegate {
    var isGPX = false
    var segments: [[RouteCoordinate]] = []
    var failure: GPXError?
    private var currentSegment: Int?
    private var count = 0
    private var stack: [String] = []
    private var container: String?

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes: [String: String]) {
        let parent = stack.last
        stack.append(elementName)
        guard stack.count <= 64 else { fail(.invalidDocument, parser); return }
        if stack.count == 1 { isGPX = elementName == "gpx" }
        if elementName == "gpx" && stack.count != 1 { fail(.invalidDocument, parser); return }
        if elementName == "trk" && parent != "gpx" { fail(.invalidDocument, parser); return }
        if elementName == "trkseg" || elementName == "rte" {
            guard currentSegment == nil, (elementName == "trkseg" && parent == "trk") || (elementName == "rte" && parent == "gpx") else { fail(.invalidDocument, parser); return }
            segments.append([]); currentSegment = segments.count - 1; container = elementName
        }
        guard elementName == "trkpt" || elementName == "rtept" else { return }
        guard let index = currentSegment,
              (elementName == "trkpt" && container == "trkseg" && parent == "trkseg") || (elementName == "rtept" && container == "rte" && parent == "rte"),
              let lat = attributes["lat"].flatMap(Double.init), let lon = attributes["lon"].flatMap(Double.init) else { fail(.invalidDocument, parser); return }
        let coordinate = RouteCoordinate(latitude: lat, longitude: lon)
        guard coordinate.isValid else { fail(.invalidCoordinate, parser); return }
        count += 1
        guard count <= 100_000 else { fail(.tooManyPoints, parser); return }
        segments[index].append(coordinate)
    }
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == container { currentSegment = nil; container = nil }
        if !stack.isEmpty { stack.removeLast() }
    }
    func parser(_ parser: XMLParser, foundExternalEntityDeclarationWithName name: String, publicID: String?, systemID: String?) { fail(.invalidDocument, parser) }
    func parser(_ parser: XMLParser, foundInternalEntityDeclarationWithName name: String, value: String?) { fail(.invalidDocument, parser) }
    private func fail(_ error: GPXError, _ parser: XMLParser) { failure = error; parser.abortParsing() }
}
