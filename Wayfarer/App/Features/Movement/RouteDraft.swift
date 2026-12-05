import Foundation

/// An undo step is a whole stroke or a waypoint edit, never an individual sample.
struct RouteDraft {
    private(set) var strokes: [[RouteCoordinate]] = []
    private var undoStack: [[[RouteCoordinate]]] = []
    private var redoStack: [[[RouteCoordinate]]] = []
    var points: [RouteCoordinate] { strokes.flatMap { $0 } }
    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }
    mutating func checkpoint() {
        undoStack.append(strokes)
        if undoStack.count > 60 { undoStack.removeFirst() }
        redoStack = []
    }
    mutating func addWaypoint(_ point: RouteCoordinate) {
        guard point.isValid, points.count < 10_000,
              points.last.map({ $0.distance(to: point) > 1 }) ?? true else { return }
        checkpoint(); strokes.append([point])
    }
    mutating func draw(_ point: RouteCoordinate, newStroke: Bool) {
        guard point.isValid, points.count < 10_000 else { return }
        if newStroke || strokes.isEmpty { checkpoint(); strokes.append([point]) }
        else if strokes.last?.last.map({ $0.distance(to: point) > 2 }) ?? true { strokes[strokes.count - 1].append(point) }
    }
    mutating func moveWaypoint(at index: Int, to point: RouteCoordinate) {
        guard point.isValid, points.indices.contains(index) else { return }
        checkpoint()
        var offset = index
        for stroke in strokes.indices {
            if offset < strokes[stroke].count { strokes[stroke][offset] = point; return }
            offset -= strokes[stroke].count
        }
    }
    mutating func clear() { guard !strokes.isEmpty else { return }; checkpoint(); strokes = [] }
    mutating func undo() { guard let previous = undoStack.popLast() else { return }; redoStack.append(strokes); strokes = previous }
    mutating func redo() { guard let next = redoStack.popLast() else { return }; undoStack.append(strokes); strokes = next }
}

/// Keeps freehand road matching bounded, while preserving every explicit waypoint.
enum RouteAnchorPolicy {
    static func anchors(_ points: [RouteCoordinate], freehand: Bool) -> [RouteCoordinate] {
        guard freehand, points.count > 12 else { return points }
        let path = MotionPath(points: points)
        guard path.length > 0 else { return points }
        return (0...11).compactMap { path.coordinate(at: path.length * Double($0) / 11) }
    }
}
