import MapKit
import SwiftUI

struct MapViewportCommand: Equatable {
    enum Action: Equatable { case zoomIn, zoomOut }
    let id = UUID()
    let action: Action
}

/// Keeps camera ownership local, so SwiftUI updates cannot fight a gesture mid-frame.
struct MapFollowPolicy {
    private(set) var isFollowing = false
    private(set) var userSuspended = false
    mutating func update(following: Bool) {
        if following && !isFollowing { userSuspended = false }
        isFollowing = following
    }
    mutating func userInteracted() { userSuspended = true }
    var canFollow: Bool { isFollowing && !userSuspended }
}

final class MapTouchObserver: UIGestureRecognizer {
    var onTouch: (() -> Void)?
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) { onTouch?(); state = .failed }
    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }
}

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
    var accessibilityID = "map.main"
    var viewportCommand: MapViewportCommand? = nil
    var followAnchor: UnitPoint = .center
    var editablePoints: [RouteCoordinate] = []
    var onEditPoint: ((Int, CLLocationCoordinate2D) -> Void)? = nil
    var onViewportChanged: ((MKCoordinateRegion) -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        let c = context.coordinator
        map.delegate = c; c.map = map; map.accessibilityIdentifier = accessibilityID
        map.showsCompass = true; map.showsScale = true
        map.pointOfInterestFilter = .includingAll
        let tap = UITapGestureRecognizer(target: c, action: #selector(Coordinator.tapped(_:)))
        tap.cancelsTouchesInView = false; tap.delegate = c
        let doubleTap = UITapGestureRecognizer(target: c, action: #selector(Coordinator.doubleTapped(_:)))
        doubleTap.numberOfTapsRequired = 2; doubleTap.cancelsTouchesInView = false; doubleTap.delegate = c
        map.addGestureRecognizer(tap); map.addGestureRecognizer(doubleTap)
        let observer = MapTouchObserver()
        observer.cancelsTouchesInView = false
        observer.onTouch = { [weak c] in c?.releaseFollow() }
        map.addGestureRecognizer(observer)
        let draw = UIPanGestureRecognizer(target: c, action: #selector(Coordinator.draw(_:)))
        draw.maximumNumberOfTouches = 1; draw.minimumNumberOfTouches = 1
        draw.delegate = c; draw.isEnabled = false
        map.addGestureRecognizer(draw); c.drawGesture = draw
        c.startDisplayLink()
        return map
    }
    func updateUIView(_ map: MKMapView, context: Context) {
        let c = context.coordinator
        c.parent = self
        let wasFollowing = c.followPolicy.canFollow
        c.followPolicy.update(following: followsSimulation)
        map.showsUserLocation = showsRealLocation
        let type: MKMapType = style == .standard ? .standard : style == .satellite ? .satellite : .hybrid
        if map.mapType != type { map.mapType = type }
        let drawing = drawingMode == "freehand"
        c.drawGesture?.isEnabled = drawing
        // Draw and Move map are explicit tools. Never modify MapKit's private recognizers.
        if map.isScrollEnabled == drawing { map.isScrollEnabled = !drawing }
        if map.isRotateEnabled == drawing { map.isRotateEnabled = !drawing }
        if c.lastPosition != position {
            c.lastPosition = position
            if let camera = position.camera {
                map.setCamera(MKMapCamera(lookingAtCenter: camera.centerCoordinate, fromDistance: camera.distance, pitch: camera.pitch, heading: camera.heading), animated: !reduceMotion)
            } else if let region = position.region { map.setRegion(region, animated: !reduceMotion) }
            else if let rect = position.rect { map.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 180, left: 32, bottom: 260, right: 32), animated: !reduceMotion) }
        }
        if let command = viewportCommand, c.lastCommand != command.id {
            c.lastCommand = command.id; c.followPolicy.userInteracted()
            let camera = map.camera.copy() as! MKMapCamera
            camera.centerCoordinateDistance = min(40_000_000, max(60, camera.centerCoordinateDistance * (command.action == .zoomIn ? 0.5 : 2)))
            map.setCamera(camera, animated: !reduceMotion)
        }
        if c.lastRoute != route {
            c.lastRoute = route
            map.removeOverlays(map.overlays)
            if route.count >= 2 { map.addOverlay(MKPolyline(coordinates: route.map(\.coordinate), count: route.count)) }
            c.updateEndpoints()
        }
        if c.lastEditable != editablePoints {
            c.lastEditable = editablePoints
            let currentlyDragging = c.waypoints.contains { map.view(for: $0)?.dragState == .dragging }
            if !currentlyDragging {
                map.removeAnnotations(c.waypoints)
                c.waypoints = editablePoints.enumerated().map { Waypoint(index: $0.offset, coordinate: $0.element.coordinate) }
                map.addAnnotations(c.waypoints)
            }
        }
        if c.lastSelection != selection {
            c.lastSelection = selection
            if let marker = c.selectionMarker { map.removeAnnotation(marker) }
            if let selection { let marker = MKPointAnnotation(); marker.title = selection.name; marker.coordinate = selection.coordinate; c.selectionMarker = marker; map.addAnnotation(marker) }
            else { c.selectionMarker = nil }
        }
        c.updateSimulated(simulated)
        if !wasFollowing && c.followPolicy.canFollow, let simulated { c.centerFollowing(simulated) }
    }
    static func dismantleUIView(_ view: MKMapView, coordinator: Coordinator) {
        coordinator.displayLink?.invalidate(); coordinator.pendingTap?.cancel(); view.delegate = nil
    }

    final class Waypoint: MKPointAnnotation {
        let index: Int
        init(index: Int, coordinate: CLLocationCoordinate2D) {
            self.index = index; super.init(); self.coordinate = coordinate
            title = "\(index + 1)"
        }
    }
    @MainActor final class Coordinator: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
        var parent: InteractiveRouteMap
        weak var map: MKMapView?
        weak var drawGesture: UIPanGestureRecognizer?
        var lastPosition: MapCameraPosition?
        var lastCommand: UUID?
        var lastRoute: [RouteCoordinate] = []
        var lastEditable: [RouteCoordinate] = []
        var lastSelection: LocationTarget?
        var selectionMarker: MKPointAnnotation?
        var routeMarkers: [MKPointAnnotation] = []
        var waypoints: [Waypoint] = []
        var movingMarker: MKPointAnnotation?
        var displayLink: CADisplayLink?
        var animationStart: RouteCoordinate?
        var animationEnd: RouteCoordinate?
        var animationTime = 0.0
        var lastDrawTime = 0.0
        var followPolicy = MapFollowPolicy()
        var pendingTap: DispatchWorkItem?
        var pendingTapPoint: CGPoint?
        var pendingTapCoordinate: CLLocationCoordinate2D?
        var lastDoubleTapTime = 0.0
        init(_ parent: InteractiveRouteMap) { self.parent = parent }
        func startDisplayLink() {
            let link = CADisplayLink(target: self, selector: #selector(frame))
            link.isPaused = true
            link.add(to: .main, forMode: .common); displayLink = link
        }
        func updateEndpoints() {
            guard let map else { return }
            guard lastRoute.count >= 2, parent.editablePoints.isEmpty, let first = lastRoute.first, let last = lastRoute.last else {
                map.removeAnnotations(routeMarkers); routeMarkers = []; return
            }
            if routeMarkers.count != 2 {
                routeMarkers = [MKPointAnnotation(), MKPointAnnotation()]
                routeMarkers[0].title = L10n.t("Start"); routeMarkers[1].title = L10n.t("End")
                routeMarkers[0].coordinate = first.coordinate; routeMarkers[1].coordinate = last.coordinate
                map.addAnnotations(routeMarkers)
            } else {
                routeMarkers[0].coordinate = first.coordinate; routeMarkers[1].coordinate = last.coordinate
            }
        }
        func updateSimulated(_ coordinate: CLLocationCoordinate2D?) {
            guard let map else { return }
            guard let coordinate else {
                if let marker = movingMarker { map.removeAnnotation(marker) }
                movingMarker = nil; animationEnd = nil; displayLink?.isPaused = true; return
            }
            let target = RouteCoordinate(coordinate)
            guard animationEnd != target else { return }
            animationStart = movingMarker.map { RouteCoordinate($0.coordinate) } ?? target
            animationEnd = target; animationTime = CACurrentMediaTime()
            if movingMarker == nil {
                let marker = MKPointAnnotation(); marker.title = L10n.t("Simulated location"); marker.coordinate = coordinate
                movingMarker = marker; map.addAnnotation(marker)
            }
            if parent.reduceMotion { moveMarker(to: coordinate); displayLink?.isPaused = true }
            else { displayLink?.isPaused = false }
        }
        @objc private func frame() {
            guard !parent.reduceMotion, let a = animationStart, let b = animationEnd else { displayLink?.isPaused = true; return }
            let t = min(1, (CACurrentMediaTime() - animationTime) / 0.2)
            let next = a.moved(metres: a.distance(to: b) * t, bearing: a.bearing(to: b))
            moveMarker(to: t >= 1 ? b.coordinate : next.coordinate)
            if t >= 1 { displayLink?.isPaused = true }
        }
        private func moveMarker(to coordinate: CLLocationCoordinate2D) {
            guard let marker = movingMarker else { return }
            marker.coordinate = coordinate
            if followPolicy.canFollow { centerFollowing(coordinate) }
        }
        func centerFollowing(_ coordinate: CLLocationCoordinate2D) {
            guard let map, followPolicy.canFollow else { return }
            if map.camera.centerCoordinateDistance > 20_000 {
                let camera = map.camera.copy() as! MKMapCamera
                camera.centerCoordinateDistance = parent.mode == .driving ? 2_000 : 700
                map.setCamera(camera, animated: false)
            }
            let actual = map.convert(coordinate, toPointTo: map)
            let desired = CGPoint(x: map.bounds.width * parent.followAnchor.x, y: map.bounds.height * parent.followAnchor.y)
            let center = CGPoint(x: map.bounds.midX + actual.x - desired.x, y: map.bounds.midY + actual.y - desired.y)
            map.setCenter(map.convert(center, toCoordinateFrom: map), animated: false)
        }
        func releaseFollow() {
            guard !followPolicy.userSuspended else { return }
            followPolicy.userInteracted(); parent.onPan()
        }
        @objc func interacted(_ gesture: UIGestureRecognizer) {
            if gesture.state == .began { releaseFollow() }
        }
        @objc func doubleTapped(_ gesture: UITapGestureRecognizer) {
            lastDoubleTapTime = CACurrentMediaTime()
            pendingTap?.cancel(); pendingTap = nil; pendingTapPoint = nil; pendingTapCoordinate = nil
            releaseFollow()
        }
        @objc func tapped(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended, let map, CACurrentMediaTime() - lastDoubleTapTime > 0.15 else { return }
            releaseFollow()
            let point = gesture.location(in: map)
            if let previous = pendingTapPoint, let coordinate = pendingTapCoordinate, hypot(point.x - previous.x, point.y - previous.y) > 24 {
                pendingTap?.cancel(); parent.onTap(coordinate)
            } else { pendingTap?.cancel() }
            let coordinate = map.convert(point, toCoordinateFrom: map)
            pendingTapPoint = point; pendingTapCoordinate = coordinate
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.pendingTapPoint = nil; self.pendingTapCoordinate = nil; self.pendingTap = nil
                self.parent.onTap(coordinate)
            }
            pendingTap = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
        }
        @objc func draw(_ gesture: UIPanGestureRecognizer) {
            guard let map else { return }
            let now = CACurrentMediaTime()
            if gesture.state == .began || gesture.state == .changed && now - lastDrawTime >= 1.0 / 30 || gesture.state == .ended {
                lastDrawTime = now
                parent.onDrawPoint(map.convert(gesture.location(in: map), toCoordinateFrom: map), gesture.state == .began)
            }
        }
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            if gestureRecognizer === drawGesture, let map, let end = lastRoute.last {
                let p = gestureRecognizer.location(in: map), q = map.convert(end.coordinate, toPointTo: map)
                return hypot(p.x - q.x, p.y - q.y) <= 44
            }
            return true
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            if gestureRecognizer is UITapGestureRecognizer {
                var view = touch.view
                while let current = view {
                    if current is MKAnnotationView { return false }
                    view = current.superview
                }
            }
            return true
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { true }
        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            let region = mapView.region
            DispatchQueue.main.async { [weak self] in self?.parent.onViewportChanged?(region) }
        }
        func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, didChange newState: MKAnnotationView.DragState, fromOldState oldState: MKAnnotationView.DragState) {
            guard let point = view.annotation as? Waypoint else { return }
            if newState == .starting { releaseFollow() }
            if newState == .ending { parent.onEditPoint?(point.index, point.coordinate); view.dragState = .none }
            if newState == .canceling { view.dragState = .none }
        }
        func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
            let renderer = MKPolylineRenderer(overlay: overlay); renderer.strokeColor = .systemTeal; renderer.lineWidth = 5; renderer.lineCap = .round; return renderer
        }
        func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation { return nil }
            let view = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: nil)
            view.canShowCallout = true
            if let point = annotation as? Waypoint {
                view.isDraggable = parent.drawingMode == "points"; view.glyphText = "\(point.index + 1)"
                view.markerTintColor = .systemTeal; view.displayPriority = .required
                view.accessibilityLabel = String(format: L10n.t("Waypoint %@"), "\(point.index + 1)")
            } else if let movingMarker, annotation === movingMarker {
                view.markerTintColor = .systemTeal; view.glyphImage = UIImage(systemName: parent.mode.symbol); view.displayPriority = .required
            } else { view.markerTintColor = .systemBlue }
            return view
        }
    }
}
