import MapKit
import SwiftUI

@MainActor final class MapViewportSnapshot {
    var region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 41.88, longitude: -87.63), span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01))
}
struct RouteEditorResult {
    let coordinates: [RouteCoordinate]
    let mode: MovementMode
    let source: RoutePlan.Source
    let destination: LocationTarget?
}

struct RouteEditorView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var draft = RouteDraft()
    @State private var mode: MovementMode
    @State private var freehand = false
    @State private var movesMap = false
    @State private var followsRoads = true
    @State private var command: MapViewportCommand?
    @State private var viewport = MapViewportSnapshot()
    @State private var builder = RoadRouteBuilder()
    @State private var buildTask: Task<Void, Never>?
    @State private var building = false
    @State private var buildID = UUID()
    @State private var error: String?
    let initialRegion: MKCoordinateRegion
    let start: LocationTarget?
    let destination: LocationTarget?
    let onUse: (RouteEditorResult) -> Void

    init(region: MKCoordinateRegion, mode: MovementMode, start: LocationTarget?, destination: LocationTarget?, onUse: @escaping (RouteEditorResult) -> Void) {
        initialRegion = region; _mode = State(initialValue: mode)
        self.start = start; self.destination = destination; self.onUse = onUse
    }
    private var points: [RouteCoordinate] { draft.points }
    private var routePoints: [RouteCoordinate] {
        guard !points.isEmpty, let destination,
              points.last!.distance(to: RouteCoordinate(destination.coordinate)) > 1 else { return points }
        return points + [RouteCoordinate(destination.coordinate)]
    }
    private var tool: String { movesMap ? "move" : freehand ? "freehand" : "points" }
    var body: some View {
        NavigationStack {
            ZStack {
                InteractiveRouteMap(position: .region(initialRegion), style: appModel.mapDisplayStyle, selection: destination,
                    route: freehand ? points : routePoints, simulated: nil, mode: mode, showsRealLocation: false, followsSimulation: false,
                    reduceMotion: reduceMotion, drawingMode: tool,
                    onTap: { coordinate in if !movesMap && !freehand { draft.addWaypoint(RouteCoordinate(coordinate)) } },
                    onDrawPoint: { coordinate, newStroke in if !movesMap { draft.draw(RouteCoordinate(coordinate), newStroke: newStroke) } }, onPan: {},
                    accessibilityID: "map.editor", viewportCommand: command, editablePoints: !freehand ? points : [],
                    onEditPoint: { index, coordinate in draft.moveWaypoint(at: index, to: RouteCoordinate(coordinate)) },
                    onViewportChanged: { viewport.region = $0 })
                    .ignoresSafeArea(edges: .bottom)
                if movesMap {
                    Image(systemName: "plus").font(.title2.weight(.light)).foregroundStyle(WayfarerStyle.accent)
                        .padding(10).background(.regularMaterial, in: Circle()).allowsHitTesting(false)
                }
                VStack(spacing: 8) {
                    editorOptions
                    Spacer(minLength: 12)
                    HStack {
                        if movesMap && !freehand {
                            Button("Add waypoint", systemImage: "plus.circle.fill") { draft.addWaypoint(RouteCoordinate(viewport.region.center)) }
                                .padding(12).wayfarerPanel(radius: 18)
                        }
                        Spacer()
                        VStack(spacing: 0) {
                            Button { command = MapViewportCommand(action: .zoomIn) } label: { Image(systemName: "plus").frame(width: 44, height: 44) }.accessibilityLabel("Zoom in")
                            Divider().frame(width: 26)
                            Button { command = MapViewportCommand(action: .zoomOut) } label: { Image(systemName: "minus").frame(width: 44, height: 44) }.accessibilityLabel("Zoom out")
                        }.wayfarerPanel(radius: 16)
                    }
                    editorActions
                }.padding(12)
                if building {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    VStack(spacing: 14) {
                        ProgressView()
                        Text("Planning Route…")
                        Button("Cancel") { cancelBuild() }
                    }.padding(24).wayfarerPanel()
                }
            }
            .localizedNavigationTitle("Draw Route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { cancelBuild(); dismiss() } } }
            .onAppear {
                viewport.region = initialRegion
                if let start { draft.addWaypoint(RouteCoordinate(start.coordinate)) }
            }
            .onDisappear { cancelBuild() }
            .alert("Route", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) { error = nil }
            } message: { Text(L10n.t(error ?? "")) }
        }
    }
    private var editorOptions: some View {
        VStack(spacing: 10) {
            Picker("Movement mode", selection: $mode) {
                ForEach(MovementMode.allCases) { Label(LocalizedStringKey($0.title), systemImage: $0.symbol).tag($0) }
            }.pickerStyle(.segmented)
            HStack(spacing: 10) {
                Picker("Drawing mode", selection: $freehand) { Text("Points").tag(false); Text("Freehand").tag(true) }.pickerStyle(.segmented).disabled(movesMap)
                Button { movesMap.toggle() } label: {
                    Label(L10n.t(movesMap ? "Draw" : "Move map"), systemImage: movesMap ? "pencil" : "hand.draw")
                        .font(.caption.weight(.semibold)).frame(minHeight: 32)
                }.buttonStyle(.bordered)
            }
            HStack {
                Text(L10n.t(movesMap ? "Move map" : "Draw"))
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Text("Follow roads").font(.subheadline).accessibilityHidden(true)
                Toggle("Follow roads", isOn: $followsRoads).labelsHidden().accessibilityLabel("Follow roads").fixedSize()
            }
            Text(L10n.t(movesMap ? "Pan or zoom, then return to Draw." : freehand ? "Draw one stroke. Continue near End; use Move map to reposition." : "Tap to add points. Select a pin, then hold and drag to edit."))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }.padding(14).wayfarerPanel(radius: 22)
    }
    private var editorActions: some View {
        VStack(spacing: 8) {
            HStack {
                Text(L10n.pointCount(routePoints.count)).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Clear") { draft.clear() }.font(.caption).frame(minHeight: 44).disabled(points.isEmpty)
            }
            HStack(spacing: 12) {
                Button { draft.undo() } label: { Image(systemName: "arrow.uturn.backward").frame(width: 44, height: 44) }.accessibilityLabel("Undo").disabled(!draft.canUndo)
                Button { draft.redo() } label: { Image(systemName: "arrow.uturn.forward").frame(width: 44, height: 44) }.accessibilityLabel("Redo").disabled(!draft.canRedo)
                Button("Use Route", action: useRoute).frame(maxWidth: .infinity, minHeight: 44).buttonStyle(.borderedProminent).disabled(MotionPath(points: routePoints).points.count < 2)
            }
        }.padding(.horizontal, 14).padding(.bottom, 12).wayfarerPanel(radius: 22)
    }
    private func useRoute() {
        let selectedPoints = routePoints, selectedMode = mode, road = followsRoads, drawn = freehand
        let id = UUID(); buildID = id
        building = true
        buildTask = Task { @MainActor in
            do {
                let coordinates = road ? try await builder.build(points: selectedPoints, mode: selectedMode, freehand: drawn) : MotionPath(points: selectedPoints).points
                try Task.checkCancellation()
                guard buildID == id else { return }
                building = false; buildTask = nil
                let endpoint = destination.flatMap { target in
                    guard let last = selectedPoints.last, last.distance(to: RouteCoordinate(target.coordinate)) < 1 else { return nil as LocationTarget? }
                    return target
                }
                onUse(RouteEditorResult(coordinates: coordinates, mode: selectedMode, source: road ? .directions : drawn ? .freehand : .manual, destination: endpoint))
                dismiss()
            } catch is CancellationError { if buildID == id { building = false } }
            catch {
                guard buildID == id else { return }
                building = false
                if !Task.isCancelled { self.error = (error as? RouteBuildError)?.localizedDescription ?? RouteBuildError.unavailable.localizedDescription }
            }
        }
    }
    private func cancelBuild() { buildID = UUID(); buildTask?.cancel(); builder.cancel(); buildTask = nil; building = false }
}
