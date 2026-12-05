import MapKit
import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var mapModel = MapViewModel()
    @State private var planner = WalkingRoutePlanner()
    private var simulation: WalkingSimulationController { appModel.movementSimulation }
    private var joystick: JoystickController { appModel.joystickController }
    @State private var isShowingDeviceSetup: Bool
    @State private var isShowingSettings: Bool
    @State private var isShowingSavedPlaces = false
    @State private var isImportingGPX = false
    @State private var exportFile: RouteExportFile?
    @State private var confirmsStop = false
    @State private var followsSimulation = false
    @State private var isShowingRouteEditor = false
    @State private var viewport = MapViewportSnapshot()
    @State private var mapCommand: MapViewportCommand?
    @State private var editorInstallID = UUID()
    @State private var isRecovering = false
    @State private var operationError: String?
    @State private var isPlanningRoute = false
    @State private var selectionCollapsed = false
    @State private var routeToSave: RoutePlan?
    @State private var routeName = ""
    @FocusState private var searchFocused: Bool

    init(showDeviceSetupInitially: Bool = false, showSettingsInitially: Bool = false) {
        _isShowingDeviceSetup = State(initialValue: showDeviceSetupInitially)
        _isShowingSettings = State(initialValue: showSettingsInitially)
    }
    var body: some View {
        ZStack {
            InteractiveRouteMap(position: mapModel.cameraPosition, style: appModel.mapDisplayStyle,
                selection: mapModel.selectedLocation, route: planner.route?.coordinates ?? [],
                simulated: simulatedCoordinate, mode: planner.mode, showsRealLocation: shouldShowRealLocation,
                followsSimulation: followsSimulation, reduceMotion: reduceMotion, drawingMode: nil,
                onTap: mapTapped, onDrawPoint: { _, _ in }, onPan: { followsSimulation = false },
                viewportCommand: mapCommand,
                followAnchor: joystick.isPresented ? UnitPoint(x: 0.5 - sin(joystick.heading) * 0.12, y: 0.5 + cos(joystick.heading) * 0.12) : .center,
                onViewportChanged: { viewport.region = $0 })
                .ignoresSafeArea()
            GeometryReader { geometry in
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: 8) {
                        toolbar
                        Spacer(minLength: 8)
                        ScrollView {
                            VStack(spacing: 12) {
                                if !joystick.isPresented { searchControls; pairingPrompt }
                                mapControls
                                statusError
                                sessionControls
                            }
                            .padding(.bottom, 8)
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .frame(maxHeight: max(240, geometry.size.height * 0.72))
                    }
                } else {
                    VStack(spacing: 10) {
                        toolbar
                        if !joystick.isPresented { searchControls; pairingPrompt }
                        Spacer(minLength: 10)
                        mapControls
                        statusError
                        sessionControls
                    }
                }
            }
            .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 8)
            recoveryOverlay
            mobileDataOverlay
        }
        .task {
            await appModel.restorePairingStatus()
            if let last = appModel.interruptedSession?.lastReportedLocation ?? appModel.resumeLocation { mapModel.center(on: last) }
            mapModel.prepareCurrentLocation(recenter: appModel.resumeLocation == nil && appModel.interruptedSession == nil)
#if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--ui-testing"), ProcessInfo.processInfo.arguments.contains("--preview-active-route") {
                planner.mode = .driving
                let destination = LocationTarget(name: "QA destination", subtitle: "", latitude: 51.51, longitude: -0.12)
                if let route = planner.install(coordinates: [.init(latitude: 51.50, longitude: -0.13), .init(latitude: 51.51, longitude: -0.12)], destination: destination, source: .manual) {
                    simulation.loadUITestRunningRoute(route, mode: .driving)
                    let position = simulation.currentCoordinate ?? destination.coordinate
                    appModel.deviceSession.loadUITestSession(at: LocationTarget(name: destination.name, subtitle: "", latitude: position.latitude, longitude: position.longitude))
                    mapModel.show(route)
                }
            }
            if ProcessInfo.processInfo.arguments.contains("--ui-testing"), ProcessInfo.processInfo.arguments.contains("--preview-joystick") {
                let target = LocationTarget(name: "QA joystick", subtitle: "", latitude: 51.50, longitude: -0.13)
                joystick.loadUITestJoystick(at: target)
                appModel.deviceSession.loadUITestSession(at: target)
                mapModel.center(on: target)
            }
#endif
        }
        .onChange(of: appModel.deviceSession.phase) { old, new in
            if case .active = new {
                mapModel.invalidateRealLocationCache()
                if case .active = old {} else if !simulation.locksDestination { SessionFeedback.confirmed(reduceMotion: reduceMotion) }
            }
            if new == .idle, appModel.deviceSession.lastStopWasConfirmed {
                followsSimulation = false; isPlanningRoute = false; selectionCollapsed = false
                planner.clear(); simulation.reset(); joystick.close()
                mapModel.showRealLocationAfterSession()
                if appModel.deviceSession.lastStopWasConfirmed { SessionFeedback.confirmed(reduceMotion: reduceMotion) }
            }
        }
        .onChange(of: mapModel.selectedLocation?.id) { _, selected in
            selectionCollapsed = false; isPlanningRoute = false
            if planner.isLoading { planner.clear() }
            if selected != nil { SessionFeedback.selection(reduceMotion: reduceMotion) }
        }
        .onChange(of: planner.mode) { _, _ in
            if planner.isLoading { planner.clear() }
        }
        .onChange(of: simulation.phase) { old, new in
            if old == .preparing, new == .walking { SessionFeedback.confirmed(reduceMotion: reduceMotion) }
            else if (old == .walking && new == .paused) || (old == .paused && new == .walking) {
                SessionFeedback.selection(reduceMotion: reduceMotion)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { appModel.deviceSession.appDidBecomeActive() }
            else { joystick.inputX = 0; joystick.inputY = 0 }
        }
        .fullScreenCover(isPresented: $isShowingRouteEditor) {
            RouteEditorView(region: viewport.region, mode: planner.mode, start: activeTarget, destination: mapModel.selectedLocation, onUse: installEditorRoute)
                .environment(appModel).liveAppLanguage()
        }
        .sheet(isPresented: $isShowingDeviceSetup) { PairingSetupView().environment(appModel).liveAppLanguage() }
        .sheet(isPresented: $isShowingSettings) { SettingsView().environment(appModel).liveAppLanguage() }
        .sheet(isPresented: $isShowingSavedPlaces) { savedPlaces.liveAppLanguage() }
        .sheet(isPresented: $isImportingGPX) { RouteDocumentPicker { result in isImportingGPX = false; importGPX(result) } }
        .sheet(item: $exportFile) { RouteFileExporter(url: $0.url) }
        .sheet(item: Binding(get: { canPresentUpdate ? appModel.updateService.latest : nil }, set: { if $0 == nil && canPresentUpdate { appModel.updateService.dismiss() } })) {
            ReleaseAvailableView(release: $0, onDismiss: appModel.updateService.dismiss).liveAppLanguage()
        }
        .alert("Save Route", isPresented: Binding(get: { routeToSave != nil }, set: { if !$0 { routeToSave = nil } })) {
            TextField("Route name", text: $routeName)
            Button("Cancel", role: .cancel) { routeToSave = nil }
            Button("Save") {
                if let routeToSave {
                    do {
                        try appModel.saveRoute(routeToSave, name: routeName, mode: simulation.mode, speed: simulation.speedMetresPerSecond)
                        SessionFeedback.confirmed(reduceMotion: reduceMotion)
                    } catch { operationError = error.localizedDescription }
                }
                routeToSave = nil
            }.disabled(routeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || routeName.count > 120)
        }
        .confirmationDialog("Stop and restore your real location?", isPresented: $confirmsStop, titleVisibility: .visible) {
            Button("Stop & Restore", role: .destructive, action: stopAll)
            Button("Cancel", role: .cancel) {}
        }
    }
    @ViewBuilder private var pairingPrompt: some View {
        if !isPaired && !appModel.hasActiveOrPendingSession {
            Button { isShowingDeviceSetup = true } label: {
                Label("Pair this iPhone to begin", systemImage: "iphone.and.arrow.forward").frame(maxWidth: .infinity).padding(12)
            }.buttonStyle(.plain).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
    @ViewBuilder private var statusError: some View {
        if let error = operationError ?? mapModel.errorMessage {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.t(error)).font(.caption).fixedSize(horizontal: false, vertical: true)
                    if error == "Install LocalDevVPN, then tap Connect VPN." {
                        Link("Get LocalDevVPN", destination: appModel.localDevVPNInstallURL).font(.subheadline).foregroundStyle(WayfarerStyle.accent)
                    }
                }
                Spacer(minLength: 4)
                Button { operationError = nil; mapModel.errorMessage = nil } label: { Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44) }
                    .accessibilityLabel("Dismiss")
            }.padding(12).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)).foregroundStyle(.red)
        }
    }
    @ViewBuilder private var sessionControls: some View {
        if joystick.isPresented { sessionCard; activeSessionBar }
        else { activeSessionBar; sessionCard }
    }
    @ViewBuilder private var sessionCard: some View {
        if joystick.isPresented { JoystickCard(controller: joystick, onClose: { joystick.close(); appModel.holdCurrentLocation() }) }
        else if let route = planner.route, let destination = planner.destination { routeCard(route, destination: destination) }
        else { selectionCard }
    }
    private var searchControls: some View {
        VStack(spacing: 6) {
            MapSearchBar(query: Binding(get: { mapModel.searchQuery }, set: mapModel.updateSearchQuery), isFocused: $searchFocused, isSearching: mapModel.isSearching,
                onSubmit: { Task { await mapModel.search() } }, onClear: mapModel.clearSearch)
                .disabled(simulation.locksDestination || isShowingRouteEditor)
            if mapModel.isShowingSuggestions && !simulation.locksDestination {
                SearchSuggestionsView(suggestions: mapModel.searchSuggestions) { suggestion in
                    searchFocused = false; followsSimulation = false
                    Task { await mapModel.selectSuggestion(suggestion) }
                }
            }
        }
    }
    private var canPresentUpdate: Bool {
        scenePhase == .active && !appModel.hasActiveOrPendingSession && !isShowingSettings && !isShowingDeviceSetup
            && !isShowingSavedPlaces && !isShowingRouteEditor && !isImportingGPX && !isRecovering
    }
    private var toolbar: some View {
        HStack(spacing: 8) {
            Button { appModel.deviceSetupWasPresented(); isShowingDeviceSetup = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "location.north.circle.fill")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(WayfarerStyle.accent)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Wayfarer").font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(.primary)
                        ConnectionBadge(state: appModel.connectionState)
                    }
                }
                .frame(minHeight: 44)
            }.buttonStyle(.plain)
            Spacer(minLength: 0)
            Button { isShowingSavedPlaces = true } label: {
                Image(systemName: "bookmark").frame(width: 44, height: 44)
            }.accessibilityLabel("Favourites and history")
                .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 15))
            Button {
                if UIApplication.shared.canOpenURL(LocalDeviceSessionCoordinator.enableURL) { appModel.deviceSession.openLocalDevVPN() }
                else { operationError = "Install LocalDevVPN, then tap Connect VPN." }
            } label: { Image(systemName: "shield.lefthalf.filled").frame(width: 44, height: 44) }
                .accessibilityLabel("Connect VPN")
                .accessibilityHint("Opens LocalDevVPN to connect, then returns to Wayfarer.")
                .disabled(appModel.hasActiveOrPendingSession)
                .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 15))
            Button { isShowingSettings = true } label: {
                Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44)
            }.accessibilityLabel("Settings")
                .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 15))
        }
        .padding(10)
        .wayfarerPanel(radius: 24)
    }
    private var mapControls: some View {
        HStack(spacing: 8) {
            if !simulation.locksDestination && !isShowingRouteEditor && !joystick.isPresented {
                Menu {
                    Button("Draw Route", systemImage: "pencil.and.outline", action: beginDrawing)
                    Button("Import GPX", systemImage: "square.and.arrow.down") { isImportingGPX = true }
                    Button("Joystick", systemImage: "gamecontroller.fill", action: startJoystick)
                } label: {
                    Label("Movement", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                        .font(.subheadline.weight(.semibold)).padding(.horizontal, 16).frame(minHeight: 48)
                }.wayfarerPanel(radius: 18)
            }
            Spacer(minLength: 0)
            Button { zoom(.zoomIn) } label: { Image(systemName: "plus").frame(width: 44, height: 48) }.wayfarerPanel(radius: 18).accessibilityLabel("Zoom in")
            Button { zoom(.zoomOut) } label: { Image(systemName: "minus").frame(width: 44, height: 48) }.wayfarerPanel(radius: 18).accessibilityLabel("Zoom out")
            Menu {
                Picker("Map Style", selection: Binding(get: { appModel.mapDisplayStyle }, set: appModel.setMapDisplayStyle)) {
                    ForEach(MapDisplayStyle.allCases) { style in
                        Text(LocalizedStringKey(style.title)).tag(style)
                    }
                }
            } label: {
                Image(systemName: "map").frame(width: 48, height: 48)
            }.wayfarerPanel(radius: 18).accessibilityLabel("Map Style")
            Button {
                if simulatedCoordinate != nil { followsSimulation = true }
                else { followsSimulation = false; mapModel.showCurrentLocation() }
            } label: {
                Image(systemName: followsSimulation ? "location.fill" : "location").frame(width: 48, height: 48)
            }.wayfarerPanel(radius: 18).accessibilityLabel(L10n.t(isSessionActive ? "Follow simulated location" : "Show my current location"))
                .accessibilityIdentifier("map.follow").accessibilityValue(L10n.t(followsSimulation ? "Following" : "Free map"))
        }
        .font(.system(size: 17, weight: .semibold))
    }
    private var selectionCard: some View {
        VStack(spacing: 0) {
            if mapModel.selectedLocation != nil {
                HStack {
                    Text(L10n.t(isPlanningRoute ? "Plan Route" : "Selected place"))
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    if isPlanningRoute && !selectionCollapsed {
                        Button("Cancel") { isPlanningRoute = false; planner.clear() }.font(.caption.weight(.semibold)).frame(minHeight: 44)
                    }
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { selectionCollapsed.toggle() }
                    } label: { Image(systemName: selectionCollapsed ? "chevron.up" : "chevron.down").frame(width: 44, height: 44) }
                        .accessibilityLabel(L10n.t(selectionCollapsed ? "Expand location details" : "Collapse location details"))
                }.padding(.horizontal, 18)
            }
            if isPlanningRoute && mapModel.selectedLocation != nil && !selectionCollapsed { routeModeControls.padding(14) }
            LocationSelectionCard(location: mapModel.selectedLocation, lastLocation: isSessionActive ? nil : appModel.resumeLocation,
                isFavourite: mapModel.selectedLocation.map(appModel.isFavourite) ?? false, isPaired: isPaired,
                sessionPhase: appModel.deviceSession.phase, localDevVPNInstallURL: appModel.localDevVPNInstallURL,
                isPreviewingWalkingRoute: planner.isLoading, walkingRouteError: planner.errorMessage,
                onToggleFavourite: { if let target = mapModel.selectedLocation { appModel.toggleFavourite(target) } },
                onClearSelection: { planner.clear(); mapModel.clearSelectedLocation() }, onDismissLast: appModel.dismissResumeLocation,
                onResumeLast: { if let target = appModel.resumeLocation { mapModel.show(target); Task { await appModel.startLocationSession(at: target) } } },
                onPreviewWalkingRoute: {
                    if isPlanningRoute { previewRoute() }
                    else { selectionCollapsed = false; isPlanningRoute = true }
                },
                onStart: { if let target = mapModel.selectedLocation { Task { await appModel.startLocationSession(at: target) } } },
                onStop: { confirmsStop = true }, mode: planner.mode, isPlanningRoute: isPlanningRoute, isCollapsed: selectionCollapsed)
        }.wayfarerPanel()
    }
    @ViewBuilder private var routeModeControls: some View {
        if dynamicTypeSize.isAccessibilitySize { movementModePicker.pickerStyle(.menu) }
        else { travelModes }
    }
    @ViewBuilder private var activeSessionBar: some View {
        switch appModel.deviceSession.phase {
        case .idle, .failed: EmptyView()
        default:
            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                VStack(alignment: .leading, spacing: 3) {
                    Label(L10n.t(activeSessionTitle), systemImage: "dot.radiowaves.left.and.right")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(WayfarerStyle.accent)
                    Text(simulation.destination?.name ?? activeTarget?.name ?? L10n.t("Location session"))
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }.frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 8) {
                    if simulation.isRunning && !simulation.isReconnecting {
                        Button(action: simulation.togglePause) {
                            Image(systemName: simulation.phase == .paused ? "play.fill" : "pause.fill").frame(width: 44, height: 44)
                        }.accessibilityLabel(L10n.t(simulation.phase == .paused ? "Resume" : "Pause"))
                    }
                    Button("Stop & Restore", role: .destructive) { confirmsStop = true }
                        .buttonStyle(.bordered).tint(.red).controlSize(.small)
                        .font(.subheadline.weight(.semibold)).fixedSize(horizontal: true, vertical: false).frame(minHeight: 44)
                        .disabled(appModel.deviceSession.phase == .stopping)
                }
            }.padding(.horizontal, 14).padding(.vertical, 6).wayfarerPanel(radius: 20)
        }
    }
    private var activeSessionTitle: String {
        switch appModel.deviceSession.phase {
        case .openingLocalDevVPN, .discovering, .connecting: return appModel.deviceSession.isReconnecting ? "Reconnecting…" : "Connecting…"
        case .stopping: return "Restoring real location…"
        case .active: return simulation.activitySnapshot?.stateTitle ?? (joystick.isPresented ? "Running" : "Holding location")
        default: return "Location session"
        }
    }
    private var travelModes: some View {
        HStack(spacing: 6) {
            ForEach(MovementMode.allCases) { mode in
                Button { planner.mode = mode; SessionFeedback.selection(reduceMotion: reduceMotion) } label: {
                    VStack(spacing: 5) {
                        Image(systemName: mode.symbol).font(.system(size: 17, weight: .semibold))
                        Text(LocalizedStringKey(mode.title)).font(.caption.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity).frame(minHeight: 52)
                    .foregroundStyle(planner.mode == mode ? WayfarerStyle.accent : .secondary)
                    .background(planner.mode == mode ? WayfarerStyle.accent.opacity(0.13) : .clear,
                                in: RoundedRectangle(cornerRadius: 17))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(LocalizedStringKey(mode.title)))
                .accessibilityAddTraits(planner.mode == mode ? .isSelected : [])
            }
        }
    }
    private var movementModePicker: some View {
        Picker("Movement mode", selection: $planner.mode) {
            ForEach(MovementMode.allCases) { mode in
                Label { Text(LocalizedStringKey(mode.title)) } icon: { Image(systemName: mode.symbol) }.tag(mode)
            }
        }
    }
    private func routeCard(_ route: RoutePlan, destination: LocationTarget) -> some View {
        WalkingRoutePreviewCard(route: route, destination: simulation.destination ?? destination, simulation: simulation, isPaired: isPaired,
            onStart: { followsSimulation = true; Task { await simulation.start(using: appModel) } }, onTogglePause: simulation.togglePause,
            onWalkBack: {
                let wasActive = simulation.isRunning || simulation.phase == .arrived
                if let reversed = simulation.prepareReturnTrip() {
                    _ = planner.install(coordinates: reversed.coordinates, destination: reversed.destination, source: reversed.source)
                    if wasActive { followsSimulation = true; Task { await simulation.start(using: appModel) } }
                }
            },
            onChooseNewLocation: { simulation.reset(); appModel.holdCurrentLocation(); planner.clear(); mapModel.clearSelectedLocation() },
            onDone: { simulation.reset(); planner.clear() }, onExport: exportGPX, onSave: {
                routeToSave = route; routeName = destination.name
            })
    }
    @ViewBuilder private var recoveryOverlay: some View {
        if let recovery = appModel.interruptedSession, appModel.deviceSession.mobileDataGuidance == nil {
            GeometryReader { geometry in
                ZStack {
                    Color.black.opacity(0.34).ignoresSafeArea()
                    VStack {
                        Spacer(minLength: 0)
                        SessionRecoveryView(recovery: recovery, maximumHeight: max(1, geometry.size.height - 24),
                            isPaired: isPaired, isResuming: isRecovering,
                            isRestoring: appModel.isRestoringInterruptedSession, errorMessage: operationError ?? appModel.interruptedSessionError,
                            onResume: { resume(recovery) },
                            onRestore: { simulation.reset(); planner.clear(); joystick.close(); Task { await appModel.restoreRealLocationFromInterruptedSession() } },
                            onAlreadyRestored: { appModel.dismissInterruptedSessionRecovery(); mapModel.showRealLocationAfterSession() },
                            onCancel: appModel.cancelInterruptedSessionRestoration,
                            onOpenDeviceSetup: { isShowingDeviceSetup = true })
                    }.padding(12)
                }
            }
        }
    }
    @ViewBuilder private var mobileDataOverlay: some View {
        if let guidance = appModel.deviceSession.mobileDataGuidance {
            Color.black.opacity(0.34).ignoresSafeArea()
            VStack {
                Spacer()
                MobileDataGuidanceView(guidance: guidance, onOpenLocalDevVPN: appModel.deviceSession.openLocalDevVPN,
                    onRetry: appModel.deviceSession.retryConnection, onUseMobileData: appModel.deviceSession.useMobileDataGuidance,
                    onMobileDataOff: appModel.deviceSession.confirmMobileDataIsOff, onCancel: appModel.stopLocationSession,
                    onDone: {
                        if appModel.isRestoringInterruptedSession { appModel.completeInterruptedSessionRestorationAfterMobileData() }
                        else { appModel.deviceSession.dismissMobileDataGuidance() }
                    })
            }.padding(12)
        }
    }
    private var savedPlaces: some View {
        SavedPlacesView(favourites: appModel.favouriteLocations, history: appModel.locationHistory, isFavourite: appModel.isFavourite,
            onSelect: { target in if !simulation.locksDestination { followsSimulation = false; mapModel.show(target) } },
            onToggleFavourite: appModel.toggleFavourite, onDeleteFavourite: appModel.removeFavourite,
            onRenameFavourite: appModel.renameFavourite, onDeleteHistory: appModel.removeFromHistory,
            onClearFavourites: appModel.clearFavouriteLocations, onClearHistory: appModel.clearLocationHistory, onSelectRoute: loadSavedRoute, onMoveFavourites: appModel.moveFavourites)
    }
    private var isPaired: Bool { if case .paired = appModel.pairingStatus { true } else { false } }
    private var isSessionActive: Bool { if case .active = appModel.deviceSession.phase { true } else { appModel.deviceSession.phase == .stopping } }
    private var shouldShowRealLocation: Bool {
        !isSessionActive && appModel.interruptedSession == nil
            && (appModel.deviceSession.lastAcceptedLocation == nil || appModel.deviceSession.lastStopWasConfirmed)
    }
    private var activeTarget: LocationTarget? { if case .active(let target) = appModel.deviceSession.phase { target } else { nil } }
    private var simulatedCoordinate: CLLocationCoordinate2D? { joystick.coordinate.flatMap { joystick.isPresented ? $0 : nil } ?? simulation.currentCoordinate ?? activeTarget?.coordinate }
    private func zoom(_ action: MapViewportCommand.Action) {
        followsSimulation = false
        mapCommand = MapViewportCommand(action: action)
    }
    private func mapTapped(_ coordinate: CLLocationCoordinate2D) {
        if searchFocused { searchFocused = false; return }
        editorInstallID = UUID()
        guard !simulation.locksDestination, !isShowingRouteEditor else { return }
        Task { await mapModel.selectDroppedPin(at: coordinate) }
    }
    private func beginDrawing() {
        editorInstallID = UUID()
        followsSimulation = false; isPlanningRoute = false; isShowingRouteEditor = true
    }
    private func installEditorRoute(_ result: RouteEditorResult) {
        guard let last = result.coordinates.last else { return }
        planner.mode = result.mode
        let id = UUID(); editorInstallID = id
        Task {
            var country = result.destination?.countryCode
            if country == nil && appModel.locationCompatibility == .automatic { country = await mapModel.countryCode(at: last.coordinate) }
            guard editorInstallID == id else { return }
            let target = LocationTarget(name: result.destination?.name ?? L10n.t("Manual Route"), subtitle: result.destination?.subtitle ?? result.mode.title,
                latitude: last.latitude, longitude: last.longitude, coordinateSource: .map, countryCode: country)
            if let route = planner.install(coordinates: result.coordinates, destination: target, source: result.source) { prepare(route) }
        }
    }
    private func previewRoute() {
        editorInstallID = UUID()
        guard let target = mapModel.selectedLocation else { return }
        Task { if let route = await planner.preview(to: target, from: activeTarget) { prepare(route) } }
    }
    private func prepare(_ route: RoutePlan) {
        simulation.prepare(route: route, destination: route.destination, mode: planner.mode)
        switch planner.mode { case .walking: simulation.speedMetresPerSecond = appModel.customWalkingSpeed; case .cycling: simulation.speedMetresPerSecond = appModel.customCyclingSpeed; case .driving: simulation.speedMetresPerSecond = appModel.customDrivingSpeed }
        followsSimulation = false; mapModel.show(route)
    }
    private func startJoystick() {
        editorInstallID = UUID()
        guard let target = activeTarget ?? mapModel.selectedLocation ?? appModel.resumeLocation else { operationError = "Choose a starting location for the joystick."; return }
        guard isPaired else { isShowingDeviceSetup = true; return }
        planner.clear(); joystick.mode = planner.mode
        switch planner.mode { case .walking: joystick.maximumSpeed = appModel.customWalkingSpeed; case .cycling: joystick.maximumSpeed = appModel.customCyclingSpeed; case .driving: joystick.maximumSpeed = appModel.customDrivingSpeed }
        followsSimulation = true
        Task { await joystick.start(at: target, using: appModel) }
    }
    private func stopAll() {
        editorInstallID = UUID()
        joystick.close()
        if simulation.locksDestination { simulation.stop(using: appModel.deviceSession) }
        else { appModel.stopLocationSession() }
    }
    private func importGPX(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let scope = url.startAccessingSecurityScopedResource(); defer { if scope { url.stopAccessingSecurityScopedResource() } }
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            let points = try GPXCodec.decode(data)
            guard let last = points.last else { return }
            let target = LocationTarget(name: url.deletingPathExtension().lastPathComponent, subtitle: "GPX route", latitude: last.latitude, longitude: last.longitude, coordinateSource: .imported)
            if let route = planner.install(coordinates: points, destination: target, source: .gpx) { prepare(route) }
        } catch { operationError = error.localizedDescription }
    }
    private func loadSavedRoute(_ saved: SavedRoute) {
        editorInstallID = UUID()
        guard !simulation.locksDestination, !joystick.isPresented, !isShowingRouteEditor, !appModel.deviceSession.isBusy else {
            operationError = "Finish the current movement before loading a saved route."
            return
        }
        guard saved.isValid else { operationError = SavedRouteError.invalid.localizedDescription; return }
        planner.mode = saved.mode
        if let route = planner.install(coordinates: saved.coordinates, destination: saved.destination, source: saved.source) {
            prepare(route)
            simulation.speedMetresPerSecond = saved.speedMetresPerSecond
            SessionFeedback.selection(reduceMotion: reduceMotion)
        }
    }
    private func exportGPX() {
        guard let route = planner.route else { return }
        do {
            let data = try GPXCodec.encode(route.coordinates, name: route.destination.name)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("Wayfarer-\(UUID().uuidString.prefix(8)).gpx")
            try data.write(to: url, options: .atomic); exportFile = RouteExportFile(url: url)
        } catch { operationError = error.localizedDescription }
    }
    private func resume(_ recovery: SessionRecoveryRecord) {
        operationError = nil
        if recovery.kind == .joystick {
            appModel.dismissInterruptedSessionRecovery(); followsSimulation = true
            Task { await joystick.start(at: recovery.lastReportedLocation, using: appModel) }; return
        }
        guard recovery.isWalkingRoute, let destination = recovery.destination else {
            appModel.dismissInterruptedSessionRecovery(); mapModel.show(recovery.lastReportedLocation)
            Task { await appModel.startLocationSession(at: recovery.lastReportedLocation) }; return
        }
        isRecovering = true; planner.mode = recovery.movementMode
        Task {
            let route: RoutePlan?
            if let stored = recovery.routeCoordinates, stored.count >= 2 {
                let path = MotionPath(points: stored)
                let accepted = RouteCoordinate(recovery.lastReportedLocation.coordinate)
                let progress = path.closestDistance(to: accepted, near: recovery.travelledDistance ?? 0)
                let remaining = path.remaining(from: progress)
                route = planner.install(coordinates: remaining, destination: destination, source: .recovery)
            } else { route = await planner.preview(to: destination, from: recovery.lastReportedLocation) }
            isRecovering = false
            guard let route else { operationError = planner.errorMessage ?? "The remaining route could not be prepared."; return }
            appModel.dismissInterruptedSessionRecovery(); simulation.prepareRecovered(route: route, recovery: recovery)
            followsSimulation = true; await simulation.start(using: appModel)
        }
    }
}
