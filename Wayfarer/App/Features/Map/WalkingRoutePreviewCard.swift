import SwiftUI

struct WalkingRoutePreviewCard: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let route: RoutePlan
    let destination: LocationTarget
    let simulation: WalkingSimulationController
    let isPaired: Bool
    let onStart: () -> Void
    let onTogglePause: () -> Void
    let onWalkBack: () -> Void
    let onChooseNewLocation: () -> Void
    let onDone: () -> Void
    let onExport: () -> Void
    let onSave: () -> Void
    @State private var collapsed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: simulation.mode.symbol).foregroundStyle(WayfarerStyle.accent).font(.title2)
                VStack(alignment: .leading) {
                    Text(L10n.t(title)).font(.headline)
                    Text(destination.name).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                }
                Spacer()
                Button { collapsed.toggle() } label: { Image(systemName: collapsed ? "chevron.up" : "chevron.down").frame(width: 44, height: 44) }.accessibilityLabel(L10n.t(collapsed ? "Expand route details" : "Collapse route details"))
                if simulation.isRunning { routeActions }
                if !simulation.locksDestination { Button(action: onDone) { Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44) }.accessibilityLabel("Close route") }
            }
            if !collapsed {
                let metricsLayout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
                metricsLayout {
                    metric("Distance", appModel.routeUnits.distanceString(simulation.isRunning || simulation.phase == .arrived ? simulation.remainingDistance : route.distance))
                    metric("Time", duration)
                    metric("Arrive", simulation.phase == .paused || simulation.isReconnecting ? "—" : Date.now.addingTimeInterval(simulation.remainingDuration).formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(L10n.language.locale)))
                }
                if simulation.locksDestination {
                    ProgressView(value: simulation.progress).tint(WayfarerStyle.accent)
                    Text(appModel.routeUnits.speedString(simulation.liveSpeed)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                } else if simulation.mode == .walking {
                    if dynamicTypeSize.isAccessibilitySize { pacePicker.pickerStyle(.menu) }
                    else { pacePicker.pickerStyle(.segmented) }
                }
                if simulation.phase != .arrived && simulation.phase != .stopping {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Speed")
                            Spacer()
                            Text(appModel.routeUnits.speedString(simulation.speedMetresPerSecond)).monospacedDigit()
                        }.font(.subheadline)
                        Slider(value: Binding(get: { simulation.speedMetresPerSecond }, set: { simulation.speedMetresPerSecond = $0 }),
                            in: simulation.mode.speedRange, onEditingChanged: { editing in
                                if !editing { simulation.refreshActivity(); SessionFeedback.selection(reduceMotion: reduceMotion) }
                            })
                            .accessibilityLabel("Route speed")
                            .accessibilityValue(appModel.routeUnits.speedString(simulation.speedMetresPerSecond))
                            .disabled(simulation.isReconnecting || simulation.phase == .preparing)
                        Text(String(format: L10n.t("Maximum %@"), appModel.routeUnits.speedString(simulation.mode.speedRange.upperBound)))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            controls
            if case .failed(let message) = simulation.phase { Text(L10n.t(message)).font(.caption).foregroundStyle(.red) }
        }
        .padding(18)
        .wayfarerPanel()
        .onChange(of: simulation.phase) { old, new in
            if old == .preparing, new == .walking {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { collapsed = true }
            }
        }
    }
    private var pacePicker: some View {
        Picker("Walking pace", selection: Binding(get: { simulation.pace }, set: { simulation.pace = $0; simulation.refreshActivity() })) {
            ForEach(WalkingPace.allCases) { Text(LocalizedStringKey($0.title)).tag($0) }
        }
    }
    private var actionLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout())
    }
    @ViewBuilder private var controls: some View {
        switch simulation.phase {
        case .idle, .failed:
            actionLayout {
                Button(action: onStart) { Label(L10n.t(simulation.mode.startTitle), systemImage: simulation.mode.symbol).frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).disabled(!isPaired)
                Button(action: onSave) { Image(systemName: "bookmark").frame(minWidth: 24, minHeight: 28) }.buttonStyle(.bordered).accessibilityLabel("Save Route")
                Button(action: onExport) { Image(systemName: "square.and.arrow.up").frame(minWidth: 24, minHeight: 28) }.buttonStyle(.bordered).accessibilityLabel("Export GPX")
            }
        case .preparing, .stopping:
            HStack { ProgressView(); Text(L10n.t(simulation.phase == .preparing ? "Starting route…" : "Restoring real location…")) }
        case .walking, .paused:
            EmptyView()
        case .arrived:
            Button(L10n.t(simulation.mode.returnTitle), systemImage: "arrow.uturn.backward", action: onWalkBack).buttonStyle(.borderedProminent)
            actionLayout {
                Button("New Location", action: onChooseNewLocation).buttonStyle(.bordered)
            }
        }
    }
    private var routeActions: some View {
        Menu {
            Button("Reverse Route", systemImage: "arrow.uturn.backward", action: onWalkBack)
            Button("New Destination", systemImage: "mappin", action: onChooseNewLocation)
            Button("Export GPX", systemImage: "square.and.arrow.up", action: onExport)
        } label: { Image(systemName: "ellipsis.circle").frame(width: 44, height: 44) }
            .accessibilityLabel("Route actions")
    }
    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(L10n.t(label)).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(.headline, design: .rounded).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
    }
    private var title: String {
        if simulation.isReconnecting { return "Reconnecting…" }
        return switch simulation.phase {
        case .arrived: "Arrived"
        case .paused: "Paused"
        case .walking: "Running"
        default: "Route Preview"
        }
    }
    private var duration: String {
        let minutes = Int(ceil(simulation.remainingDuration / 60))
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = minutes < 60 ? [.minute] : [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        var calendar = Calendar.current
        calendar.locale = L10n.language.locale
        formatter.calendar = calendar
        return formatter.string(from: max(60, simulation.remainingDuration)) ?? "—"
    }
}
