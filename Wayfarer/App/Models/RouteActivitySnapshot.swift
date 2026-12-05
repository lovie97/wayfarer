import Foundation

struct RouteActivitySnapshot {
    enum State: String { case running, paused, reconnecting, arrived }
    let mode: MovementMode
    let destination: String
    let state: State
    let remainingSeconds: Double
    var confirmedProgress: Double = 0
    var completedUnits: Int64 {
        guard confirmedProgress.isFinite else { return 0 }
        return Int64((min(1, max(0, confirmedProgress)) * 10_000).rounded(.down))
    }

    var stateKey: String { "\(mode.rawValue):\(state.rawValue):\(destination)" }
    var stateTitle: String {
        switch state {
        case .running: "Running"
        case .paused: "Paused"
        case .reconnecting: "Reconnecting…"
        case .arrived: "Arrived"
        }
    }
    func subtitle(now: Date = .now) -> String {
        switch state {
        case .paused: return "\(destination) · \(L10n.t("ETA resumes when moving"))"
        case .reconnecting: return "\(destination) · \(L10n.t("ETA unavailable while reconnecting"))"
        case .arrived: return "\(destination) · \(L10n.t("Holding location"))"
        case .running:
            let seconds = remainingSeconds.isFinite ? min(31_536_000, max(0, remainingSeconds)) : 0
            let arrival = now.addingTimeInterval(seconds).formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(L10n.language.locale))
            let formatter = DateComponentsFormatter()
            formatter.allowedUnits = seconds < 3600 ? [.minute] : [.hour, .minute]
            formatter.unitsStyle = .abbreviated
            var calendar = Calendar.current; calendar.locale = L10n.language.locale; formatter.calendar = calendar
            let remaining = formatter.string(from: max(60, seconds)) ?? "—"
            return String(format: L10n.t("ETA %@ · %@ remaining"), arrival, remaining)
        }
    }
}
