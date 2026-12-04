import MapKit
import SwiftUI

struct InteractiveRouteMap: UIViewRepresentable {
    let position: MapCameraPosition
    let style: MapDisplayStyle
    let selection: LocationTarget?
    let route: [RouteCoordinate]
    let simulated: CLLocationCoordinate2D?
    let mode: MovementMode
    let showsRealLocation: Bool
    let followsSimulation: Bool
    let reduceMotion: Bool
    let drawingMode: String?
    let onTap: (CLLocationCoordinate2D) -> Void
    let onDrawPoint: (CLLocationCoordinate2D, Bool) -> Void
    let onPan: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.showsCompass = false; map.showsScale = true
        let compass = MKCompassButton(mapView: map)
        compass.compassVisibility = .adaptive
        compass.translatesAutoresizingMaskIntoConstraints = false
        compass.accessibilityLabel = L10n.t("Return map to north")
        map.addSubview(compass)
        NSLayoutConstraint.activate([
            compass.trailingAnchor.constraint(equalTo: map.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            compass.topAnchor.constraint(equalTo: map.safeAreaLayoutGuide.topAnchor, constant: 180),
            compass.widthAnchor.constraint(equalToConstant: 44),
            compass.heightAnchor.constraint(equalToConstant: 44)
        ])
        map.pointOfInterestFilter = .includingAll
        context.coordinator.map = map
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:)))
        tap.delegate = context.coordinator; map.addGestureRecognizer(tap)
        let draw = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.draw(_:)))
        draw.maximumNumberOfTouches = 1; draw.minimumNumberOfTouches = 1
        draw.delegate = context.coordinator; draw.isEnabled = false
        map.addGestureRecognizer(draw)
        context.coordinator.drawGesture = draw
        context.coordinator.startDisplayLink()
        return map
    }
    func updateUIView(_ map: MKMapView, context: Context) {
        let c = context.coordinator
        c.parent = self
        map.showsUserLocation = showsRealLocation
        switch style { case .standard: map.mapType = .standard; case .satellite: map.mapType = .satellite; case .hybrid: map.mapType = .hybrid }
        c.drawGesture?.isEnabled = drawingMode == "freehand"
        for pan in map.subviews.flatMap({ $0.gestureRecognizers ?? [] }).compactMap({ $0 as? UIPanGestureRecognizer }) {
            pan.minimumNumberOfTouches = drawingMode == "freehand" ? 2 : 1
        }
        if c.lastPosition != position {
            c.lastPosition = position
            if let camera = position.camera {
                map.setCamera(MKMapCamera(lookingAtCenter: camera.centerCoordinate, fromDistance: camera.distance, pitch: camera.pitch, heading: camera.heading), animated: !reduceMotion)
            } else if let region = position.region { map.setRegion(region, animated: !reduceMotion) }
            else if let rect = position.rect { map.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 180, left: 32, bottom: 310, right: 32), animated: !reduceMotion) }
        }
        if c.lastRoute != route {
            c.lastRoute = route
            map.removeOverlays(map.overlays)
            if route.count >= 2 { map.addOverlay(MKPolyline(coordinates: route.map(\.coordinate), count: route.count)) }
            for marker in c.routeMarkers { map.removeAnnotation(marker) }
            c.routeMarkers = []
            if let first = route.first, let last = route.last, route.count >= 2 {
                for (name, point) in [("Start", first), ("End", last)] {
                    let marker = MKPointAnnotation(); marker.title = L10n.t(name); marker.coordinate = point.coordinate
                    c.routeMarkers.append(marker); map.addAnnotation(marker)
                }
            }
        }
        if c.lastSelection != selection {
            c.lastSelection = selection
            if let marker = c.selectionMarker { map.removeAnnotation(marker) }
            if let selection { let marker = MKPointAnnotation(); marker.title = selection.name; marker.coordinate = selection.coordinate; c.selectionMarker = marker; map.addAnnotation(marker) }
            else { c.selectionMarker = nil }
        }
        c.updateSimulated(simulated)
    }
    static func dismantleUIView(_ view: MKMapView, coordinator: Coordinator) { coordinator.displayLink?.invalidate(); view.delegate = nil }

    @MainActor final class Coordinator: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
        var parent: InteractiveRouteMap
        weak var map: MKMapView?
        weak var drawGesture: UIPanGestureRecognizer?
        var lastPosition: MapCameraPosition?
        var lastRoute: [RouteCoordinate] = []
        var lastSelection: LocationTarget?
        var selectionMarker: MKPointAnnotation?
        var routeMarkers: [MKPointAnnotation] = []
        var movingMarker: MKPointAnnotation?
        var displayLink: CADisplayLink?
        var animationStart: RouteCoordinate?
        var animationEnd: RouteCoordinate?
        var animationTime = 0.0
        init(_ parent: InteractiveRouteMap) { self.parent = parent }
        func startDisplayLink() {
            let link = CADisplayLink(target: self, selector: #selector(frame))
            link.add(to: .main, forMode: .common); displayLink = link
        }
        func updateSimulated(_ coordinate: CLLocationCoordinate2D?) {
            guard let map else { return }
            guard let coordinate else {
                if let marker = movingMarker { map.removeAnnotation(marker) }
                movingMarker = nil; animationEnd = nil; return
            }
            let target = RouteCoordinate(coordinate)
            guard animationEnd != target else { return }
            animationStart = movingMarker.map { RouteCoordinate($0.coordinate) } ?? target
            animationEnd = target; animationTime = CACurrentMediaTime()
            if movingMarker == nil {
                let marker = MKPointAnnotation(); marker.title = L10n.t("Simulated location"); marker.coordinate = coordinate
                movingMarker = marker; map.addAnnotation(marker)
            }
            if parent.reduceMotion { moveMarker(to: coordinate) }
        }
        @objc private func frame() {
            guard !parent.reduceMotion, let a = animationStart, let b = animationEnd else { return }
            let t = min(1, (CACurrentMediaTime() - animationTime) / 0.2)
            let next = a.moved(metres: a.distance(to: b) * t, bearing: a.bearing(to: b))
            moveMarker(to: next.coordinate)
        }
        private func moveMarker(to coordinate: CLLocationCoordinate2D) {
            guard let map, let marker = movingMarker else { return }
            marker.coordinate = coordinate
            if parent.followsSimulation {
                let camera = map.camera.copy() as! MKMapCamera
                camera.centerCoordinate = coordinate
                if camera.centerCoordinateDistance > 20_000 { camera.centerCoordinateDistance = parent.mode == .driving ? 2_000 : 700 }
                map.setCamera(camera, animated: false)
            }
        }
        @objc func tapped(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended, let map else { return }
            parent.onTap(map.convert(gesture.location(in: map), toCoordinateFrom: map))
        }
        @objc func draw(_ gesture: UIPanGestureRecognizer) {
            guard let map, gesture.state == .began || gesture.state == .changed else { return }
            parent.onDrawPoint(map.convert(gesture.location(in: map), toCoordinateFrom: map), gesture.state == .began)
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            gestureRecognizer === drawGesture || otherGestureRecognizer === drawGesture
        }
        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            for subview in mapView.subviews {
                for gesture in subview.gestureRecognizers ?? [] {
                    guard gesture is UIPanGestureRecognizer else { continue }
                    if gesture.state == .began || gesture.state == .changed { parent.onPan(); return }
                }
            }
        }
        func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
            let renderer = MKPolylineRenderer(overlay: overlay); renderer.strokeColor = .systemTeal; renderer.lineWidth = 5; renderer.lineCap = .round; return renderer
        }
        func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation { return nil }
            let view = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: nil)
            view.canShowCallout = true
            if let movingMarker, annotation === movingMarker { view.markerTintColor = .systemTeal; view.glyphImage = UIImage(systemName: parent.mode.symbol); view.displayPriority = .required }
            else { view.markerTintColor = .systemBlue }
            return view
        }
    }
}
