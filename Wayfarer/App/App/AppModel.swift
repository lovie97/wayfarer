import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    private static let onboardingKey = "hasCompletedOnboarding"
    private static let favouritesKey = "favouriteLocations"
    private static let historyKey = "locationHistory"
    private static let dismissedResumeLocationKey = "dismissedResumeLocation"
    private static let appearanceKey = "appAppearance"
    private static let mapDisplayStyleKey = "mapDisplayStyle"
    private static let activeSessionRecoveryKey = "activeSessionRecovery"
    private static let anonymousUsageStatisticsKey = "sharesAnonymousUsageStatistics"

    @ObservationIgnored var onMovementPhase: ((DeviceSessionPhase) -> Void)?
    private let preferences: UserDefaults

    private(set) var hasCompletedOnboarding: Bool
    private(set) var shouldPresentDeviceSetup = false
    private(set) var connectionState: ConnectionState = .notConfigured
    private(set) var pairingStatus: PairingStatus = .checking
    private(set) var pairingOperationError: String?
    private(set) var selectedTarget: LocationTarget?
    private(set) var favouriteLocations: [LocationTarget]
    private(set) var locationHistory: [LocationTarget]
    private(set) var savedRoutes: [SavedRoute]
    private(set) var dismissedResumeLocationID: String?
    private(set) var appearance: AppAppearance
    private(set) var mapDisplayStyle: MapDisplayStyle
    private(set) var routeUnits: RouteUnits
    private(set) var locationCompatibility: LocationCompatibility
    private(set) var customWalkingSpeed: Double
    private(set) var customCyclingSpeed: Double
    private(set) var customDrivingSpeed: Double
    private(set) var sharesAnonymousUsageStatistics: Bool
    private(set) var interruptedSession: SessionRecoveryRecord?
    private(set) var isRestoringInterruptedSession = false
    private(set) var interruptedSessionError: String?

    private var activeSessionRecovery: SessionRecoveryRecord?
    private var lastRecoverySaveDate: Date?
    private var restorationReachedActiveSession = false
    private var pendingSessionAnalyticsEvent: UsageAnalyticsEvent?
    private var isPreparingLocationSession = false

    let pairingService: any PairingService
    let onDevicePairing: OnDevicePairingCoordinator
    let deviceSession: LocalDeviceSessionCoordinator
    let movementSimulation = WalkingSimulationController()
    let joystickController = JoystickController()
    let updateService = UpdateService()
    private let usageAnalytics: UsageAnalyticsService
    let localDevVPNInstallURL = URL(string: "https://apps.apple.com/app/localdevvpn/id6755608044")!

    init(
        pairingService: any PairingService = SecurePairingService(),
        preferences: UserDefaults = .standard
    ) {
        self.pairingService = pairingService
        self.onDevicePairing = .shared
        self.deviceSession = LocalDeviceSessionCoordinator()
        self.usageAnalytics = UsageAnalyticsService(preferences: preferences)
        self.preferences = preferences
        let hasCompletedOnboarding = preferences.bool(forKey: Self.onboardingKey)
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.favouriteLocations = Self.locations(forKey: Self.favouritesKey, in: preferences)
        self.locationHistory = Self.locations(forKey: Self.historyKey, in: preferences)
        self.savedRoutes = SavedRouteLibrary.load(from: preferences)
        self.dismissedResumeLocationID = preferences.string(forKey: Self.dismissedResumeLocationKey)
        self.appearance = AppAppearance(
            rawValue: preferences.string(forKey: Self.appearanceKey) ?? ""
        ) ?? .automatic
        self.mapDisplayStyle = MapDisplayStyle(
            rawValue: preferences.string(forKey: Self.mapDisplayStyleKey) ?? ""
        ) ?? .standard
        self.routeUnits = RouteUnits(rawValue: preferences.string(forKey: "routeUnits") ?? "") ?? .regionalDefault
        self.locationCompatibility = LocationCompatibility(rawValue: preferences.string(forKey: "locationCompatibility") ?? "") ?? .off
        self.customWalkingSpeed = Self.storedSpeed("walkingSpeed", in: preferences, fallback: 1.4, range: 0.2...4)
        self.customCyclingSpeed = Self.storedSpeed("cyclingSpeed", in: preferences, fallback: 5.5, range: 0.5...25)
        self.customDrivingSpeed = Self.storedSpeed("drivingSpeed", in: preferences, fallback: 13.9, range: 0.5...70)
        self.sharesAnonymousUsageStatistics = Self.initialUsageStatisticsPreference(
            in: preferences
        )
        self.interruptedSession = Self.recoveryRecord(in: preferences)

        deviceSession.transformLocation = { [weak self] target in
            self?.locationCompatibility.deviceTarget(target) ?? target
        }
        deviceSession.onActivity = { [weak self] activity in
            guard let self else { return }
            switch activity {
            case .connectionHelpShown:
                self.usageAnalytics.record(.connectionHelpShown, enabled: self.sharesAnonymousUsageStatistics)
            case .connectionRetried:
                self.usageAnalytics.record(.connectionRetried, enabled: self.sharesAnonymousUsageStatistics)
            case .recoveredSession:
                self.usageAnalytics.record(.recoveredSession, enabled: self.sharesAnonymousUsageStatistics)
            case .failure(let stage, let scheduler):
                guard let category = UsageFailureStage(rawValue: stage.rawValue), let schedulerCategory = UsageSchedulerStatus(rawValue: scheduler.rawValue) else { return }
                self.usageAnalytics.recordFailure(stage: category, disposition: .recoverable, scheduler: schedulerCategory, enabled: self.sharesAnonymousUsageStatistics)
            }
        }
        deviceSession.onPhaseChange = { [weak self] phase in
            guard let self else { return }
            self.applyDeviceSessionPhase(phase)
            self.movementSimulation.handleDeviceSessionPhase(phase, deviceSession: self.deviceSession)
            self.joystickController.handle(phase, session: self.deviceSession)
            self.onMovementPhase?(phase)
        }

#if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--ui-testing"), ProcessInfo.processInfo.arguments.contains("--preview-update") {
            updateService.loadUITestRelease()
        }
#endif
        if hasCompletedOnboarding {
            usageAnalytics.recordActivation(enabled: sharesAnonymousUsageStatistics)
            usageAnalytics.reportInstallCountryIfNeeded()
        }
    }

    func chooseTarget(_ target: LocationTarget) {
        selectedTarget = target
        addToHistory(target)
    }

    var resumeLocation: LocationTarget? {
        guard let lastLocation = locationHistory.first else { return nil }
        return lastLocation.id == dismissedResumeLocationID ? nil : lastLocation
    }

    func dismissResumeLocation() {
        guard let lastLocation = locationHistory.first else { return }
        dismissedResumeLocationID = lastLocation.id
        preferences.set(lastLocation.id, forKey: Self.dismissedResumeLocationKey)
    }

    func isFavourite(_ target: LocationTarget) -> Bool {
        favouriteLocations.contains { $0.id == target.id }
    }

    func toggleFavourite(_ target: LocationTarget) {
        if let index = favouriteLocations.firstIndex(where: { $0.id == target.id }) {
            favouriteLocations.remove(at: index)
        } else {
            favouriteLocations.insert(target, at: 0)
        }
        save(favouriteLocations, forKey: Self.favouritesKey)
    }

    func removeFavourite(_ target: LocationTarget) {
        favouriteLocations.removeAll { $0.id == target.id }
        save(favouriteLocations, forKey: Self.favouritesKey)
    }

    func renameFavourite(_ target: LocationTarget, to proposedName: String) {
        let name = proposedName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            !name.isEmpty,
            let index = favouriteLocations.firstIndex(where: { $0.id == target.id })
        else { return }

        let renamed = LocationTarget(
            name: name,
            subtitle: target.subtitle,
            latitude: target.latitude,
            longitude: target.longitude,
            coordinateSource: target.coordinateSource,
            countryCode: target.countryCode
        )
        favouriteLocations[index] = renamed
        if selectedTarget?.id == target.id {
            selectedTarget = renamed
        }
        save(favouriteLocations, forKey: Self.favouritesKey)
    }

    func removeFromHistory(_ target: LocationTarget) {
        locationHistory.removeAll { $0.id == target.id }
        save(locationHistory, forKey: Self.historyKey)
    }

    func clearLocationHistory() {
        locationHistory = []
        dismissedResumeLocationID = nil
        preferences.removeObject(forKey: Self.historyKey)
    }

    func clearFavouriteLocations() {
        favouriteLocations = []
        preferences.removeObject(forKey: Self.favouritesKey)
    }

    func setAppearance(_ appearance: AppAppearance) {
        self.appearance = appearance
        preferences.set(appearance.rawValue, forKey: Self.appearanceKey)
    }

    func setMapDisplayStyle(_ style: MapDisplayStyle) {
        mapDisplayStyle = style
        preferences.set(style.rawValue, forKey: Self.mapDisplayStyleKey)
    }

    func moveFavourites(from offsets: IndexSet, to destination: Int) {
        let moving = offsets.sorted().compactMap { favouriteLocations.indices.contains($0) ? favouriteLocations[$0] : nil }
        let retained = favouriteLocations.enumerated().filter { !offsets.contains($0.offset) }.map(\.element)
        let insertion = min(max(0, destination - offsets.filter { $0 < destination }.count), retained.count)
        favouriteLocations = Array(retained.prefix(insertion)) + moving + Array(retained.dropFirst(insertion))
        save(favouriteLocations, forKey: Self.favouritesKey)
    }

    func setRouteUnits(_ units: RouteUnits) { routeUnits = units; preferences.set(units.rawValue, forKey: "routeUnits") }
    func setLocationCompatibility(_ value: LocationCompatibility) { locationCompatibility = value; preferences.set(value.rawValue, forKey: "locationCompatibility") }
    func setCustomWalkingSpeed(_ value: Double) { guard value.isFinite else { return }; customWalkingSpeed = min(4, max(0.2, value)); preferences.set(customWalkingSpeed, forKey: "walkingSpeed") }
    func setCustomCyclingSpeed(_ value: Double) { guard value.isFinite else { return }; customCyclingSpeed = min(25, max(0.5, value)); preferences.set(customCyclingSpeed, forKey: "cyclingSpeed") }
    func setCustomDrivingSpeed(_ value: Double) { guard value.isFinite else { return }; customDrivingSpeed = min(70, max(0.5, value)); preferences.set(customDrivingSpeed, forKey: "drivingSpeed") }

    func saveRoute(_ route: RoutePlan, name: String, mode: MovementMode, speed: Double) throws {
        let saved = SavedRoute(name: name.trimmingCharacters(in: .whitespacesAndNewlines), coordinates: route.coordinates,
            destination: route.destination, source: route.source, mode: mode, speedMetresPerSecond: speed)
        guard saved.isValid else { throw SavedRouteError.invalid }
        try persistRoutes([saved] + savedRoutes)
    }
    func renameRoute(_ route: SavedRoute, name: String) throws {
        var updated = savedRoutes
        guard let index = updated.firstIndex(where: { $0.id == route.id }) else { return }
        updated[index].name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard updated[index].isValid else { throw SavedRouteError.invalid }
        try persistRoutes(updated)
    }
    func removeRoute(_ route: SavedRoute) {
        savedRoutes.removeAll { $0.id == route.id }
        save(savedRoutes, forKey: SavedRouteLibrary.key)
    }
    private func persistRoutes(_ routes: [SavedRoute]) throws {
        guard SavedRouteLibrary.isValid(routes) else { throw SavedRouteError.limit }
        let data = try JSONEncoder().encode(routes)
        guard data.count <= 4_000_000 else { throw SavedRouteError.limit }
        preferences.set(data, forKey: SavedRouteLibrary.key)
        savedRoutes = routes
    }

    func backupData() throws -> Data {
        try WayfarerBackup(favourites: favouriteLocations, history: locationHistory, savedRoutes: savedRoutes, preferences: BackupPreferences(appearance: appearance, mapStyle: mapDisplayStyle, routeUnits: routeUnits, locationCompatibility: locationCompatibility, walkingSpeed: customWalkingSpeed, cyclingSpeed: customCyclingSpeed, drivingSpeed: customDrivingSpeed)).encoded()
    }

    func restoreBackup(_ data: Data) throws {
        guard !hasActiveOrPendingSession else { throw BackupError.activeSession }
        let backup = try WayfarerBackup.decode(data)
        // Validate the entire archive before mutating any local preferences.
        favouriteLocations = backup.favourites
        locationHistory = backup.history
        savedRoutes = backup.savedRoutes ?? []
        save(savedRoutes, forKey: SavedRouteLibrary.key)
        save(favouriteLocations, forKey: Self.favouritesKey)
        save(locationHistory, forKey: Self.historyKey)
        setAppearance(backup.preferences.appearance)
        setMapDisplayStyle(backup.preferences.mapStyle)
        setRouteUnits(backup.preferences.routeUnits)
        setLocationCompatibility(backup.preferences.locationCompatibility)
        setCustomWalkingSpeed(backup.preferences.walkingSpeed)
        setCustomCyclingSpeed(backup.preferences.cyclingSpeed)
        setCustomDrivingSpeed(backup.preferences.drivingSpeed)
        dismissedResumeLocationID = nil
        preferences.removeObject(forKey: Self.dismissedResumeLocationKey)
    }

    var hasActiveOrPendingSession: Bool {
        if interruptedSession != nil || isPreparingLocationSession || isRestoringInterruptedSession { return true }
        switch deviceSession.phase {
        case .idle: return false
        case .failed: return activeSessionRecovery != nil || interruptedSession != nil
        default: return true
        }
    }

    /// A new pairing may repair an interrupted session without deleting its recovery record.
    var canModifyPairing: Bool {
        guard !isPreparingLocationSession,
              !isRestoringInterruptedSession,
              !onDevicePairing.isRunning,
              pairingStatus != .checking,
              pairingStatus != .importing,
              deviceSession.canBeginSession else { return false }
        switch deviceSession.phase {
        case .idle, .failed: return true
        default: return false
        }
    }

    var pairingConnectionFailure: String? {
        if let pairingOperationError { return pairingOperationError }
        if case .failed(let message) = connectionState { return message }
        return nil
    }

    private static func storedSpeed(_ key: String, in preferences: UserDefaults, fallback: Double, range: ClosedRange<Double>) -> Double {
        let value = preferences.double(forKey: key)
        return value.isFinite && range.contains(value) ? value : fallback
    }

    func setSharesAnonymousUsageStatistics(_ enabled: Bool) {
        sharesAnonymousUsageStatistics = enabled
        preferences.set(enabled, forKey: Self.anonymousUsageStatisticsKey)

        if enabled, hasCompletedOnboarding {
            usageAnalytics.recordActivation(enabled: true)
        } else if !enabled {
            usageAnalytics.revokeLocalIdentity()
        }
    }

    func completeOnboarding() {
        preferences.set(
            sharesAnonymousUsageStatistics,
            forKey: Self.anonymousUsageStatisticsKey
        )
        preferences.set(true, forKey: Self.onboardingKey)
        shouldPresentDeviceSetup = true
        hasCompletedOnboarding = true
        usageAnalytics.record(
            .onboardingCompleted,
            enabled: sharesAnonymousUsageStatistics
        )
        usageAnalytics.recordActivation(enabled: sharesAnonymousUsageStatistics)
        usageAnalytics.reportInstallCountryIfNeeded()
    }

    func deviceSetupWasPresented() {
        shouldPresentDeviceSetup = false
    }

    func resetApp() async throws {
        guard !hasActiveOrPendingSession else { throw BackupError.activeSession }
        let installCountReported = preferences.bool(forKey: UsageAnalyticsService.installReportedKey)
        onDevicePairing.reset()
        deviceSession.reset()
        movementSimulation.reset(); joystickController.close()
        try await pairingService.removeRecord()

        if let bundleIdentifier = Bundle.main.bundleIdentifier {
            preferences.removePersistentDomain(forName: bundleIdentifier)
        } else {
            preferences.removeObject(forKey: Self.onboardingKey)
        }

        preferences.set(installCountReported, forKey: UsageAnalyticsService.installReportedKey)
        preferences.removeObject(forKey: "wayfarer.language")
        selectedTarget = nil
        routeUnits = .regionalDefault
        locationCompatibility = .off
        customWalkingSpeed = 1.4
        customCyclingSpeed = 5.5
        customDrivingSpeed = 13.9
        dismissedResumeLocationID = nil
        favouriteLocations = []
        locationHistory = []
        savedRoutes = []
        preferences.removeObject(forKey: SavedRouteLibrary.key)
        appearance = .automatic
        mapDisplayStyle = .standard
        sharesAnonymousUsageStatistics = false
        interruptedSession = nil
        activeSessionRecovery = nil
        isRestoringInterruptedSession = false
        interruptedSessionError = nil
        pairingStatus = .notPaired
        pairingOperationError = nil
        connectionState = .notConfigured
        shouldPresentDeviceSetup = false
        hasCompletedOnboarding = false
        usageAnalytics.revokeLocalIdentity()
    }

    func restorePairingStatus() async {
        pairingStatus = .checking

        do {
            if let summary = try await pairingService.storedRecord() {
                pairingStatus = .paired(summary)
                if deviceSession.phase == .idle {
                    connectionState = .ready
                }
            } else {
                pairingStatus = .notPaired
                connectionState = .notConfigured
            }
        } catch {
            pairingStatus = .failed(message: error.localizedDescription)
            connectionState = .failed(message: error.localizedDescription)
        }
    }

    func importPairingRecord(from url: URL) async {
        guard canModifyPairing else { return }
        onDevicePairing.reset()
        let previousStatus = pairingStatus
        pairingOperationError = nil
        pairingStatus = .importing

        do {
            let summary = try await pairingService.importRecord(from: url)
            pairingStatus = .paired(summary)
            connectionState = .ready
        } catch {
            pairingOperationError = error.localizedDescription
            if case .paired = previousStatus {
                pairingStatus = previousStatus
            } else {
                pairingStatus = .failed(message: error.localizedDescription)
            }
        }
    }

    func startOnDevicePairing() {
        guard canModifyPairing else { return }
        pairingOperationError = nil
        onDevicePairing.start { [weak self] record, hostAltIRK in
            guard let self else {
                throw PairingServiceError.corruptStoredRecord
            }
            return try await self.commitGeneratedPairingRecord(record, hostAltIRK: hostAltIRK)
        }
    }

    /// Called after the native handshake. Failed saves leave the existing identity and recovery intact.
    func commitGeneratedPairingRecord(_ record: Data, hostAltIRK: Data?) async throws -> PairingRecordSummary {
        let summary = try await pairingService.storeGeneratedRecord(record, hostAltIRK: hostAltIRK)
        pairingOperationError = nil
        pairingStatus = .paired(summary)
        connectionState = .ready
        usageAnalytics.record(.pairingCompleted, enabled: sharesAnonymousUsageStatistics)
        return summary
    }

    func cancelOnDevicePairing() {
        onDevicePairing.cancel()
    }

    func startLocationSession(at target: LocationTarget) async {
        await startLocationSession(
            at: target,
            selectedTarget: target,
            historyTarget: target,
            recovery: .fixed(at: target)
        )
    }

    func startWalkingLocationSession(
        at initialTarget: LocationTarget,
        destination: LocationTarget,
        paceMetresPerSecond: Double
    ) async {
        await startLocationSession(
            at: initialTarget,
            selectedTarget: destination,
            historyTarget: destination,
            recovery: .walking(
                from: initialTarget,
                to: destination,
                paceMetresPerSecond: paceMetresPerSecond
            )
        )
    }

    func startMovementLocationSession(at initialTarget: LocationTarget, destination: LocationTarget, mode: MovementMode, speedMetresPerSecond: Double, route: [RouteCoordinate]) async {
        var recovery = SessionRecoveryRecord.walking(from: initialTarget, to: destination, paceMetresPerSecond: speedMetresPerSecond)
        recovery.mode = mode
        recovery.speedMetresPerSecond = speedMetresPerSecond
        recovery.routeCoordinates = route
        recovery.travelledDistance = 0
        recovery.isPaused = false
        await startLocationSession(at: initialTarget, selectedTarget: destination, historyTarget: destination, recovery: recovery)
    }

    func startJoystickLocationSession(at target: LocationTarget) async {
        var recovery = SessionRecoveryRecord.fixed(at: target)
        recovery.kind = .joystick
        await startLocationSession(at: target, selectedTarget: target, historyTarget: target, recovery: recovery)
    }

    func holdCurrentLocation() {
        guard let target = deviceSession.lastAcceptedLocation else { return }
        activeSessionRecovery = .fixed(at: target)
        persistActiveSessionRecovery(at: target)
    }

    private func checkpoint(_ record: SessionRecoveryRecord) -> SessionRecoveryRecord {
        var result = record
        if record.kind == .walkingRoute, let route = record.routeCoordinates, route.count >= 2 {
            let path = MotionPath(points: route)
            let accepted = RouteCoordinate(latitude: record.lastReportedLocation.latitude, longitude: record.lastReportedLocation.longitude)
            result.travelledDistance = path.closestDistance(to: accepted, near: record.travelledDistance ?? 0)
        }
        return result
    }

    func updateMovementRecovery(route: [RouteCoordinate], distance: Double, paused: Bool, mode: MovementMode, speed: Double) {
        guard var recovery = activeSessionRecovery, recovery.kind == .walkingRoute else { return }
        let pauseChanged = recovery.isPaused != paused
        recovery.routeCoordinates = route
        recovery.travelledDistance = distance
        recovery.isPaused = paused
        recovery.mode = mode
        recovery.speedMetresPerSecond = speed
        recovery.walkingPaceMetresPerSecond = speed
        recovery.updatedAt = Date()
        activeSessionRecovery = recovery
        let now = Date()
        guard pauseChanged || lastRecoverySaveDate == nil || now.timeIntervalSince(lastRecoverySaveDate ?? .distantPast) >= 5 else { return }
        if let data = try? JSONEncoder().encode(checkpoint(recovery)) {
            preferences.set(data, forKey: Self.activeSessionRecoveryKey)
            lastRecoverySaveDate = now
        }
    }

    private func startLocationSession(
        at deviceTarget: LocationTarget,
        selectedTarget: LocationTarget,
        historyTarget: LocationTarget,
        recovery: SessionRecoveryRecord
    ) async {
        guard !isPreparingLocationSession, !isRestoringInterruptedSession, !onDevicePairing.isRunning else {
            connectionState = .failed(message: "Wait for the current connection operation to finish, then try again.")
            return
        }
        guard case .paired = pairingStatus else {
            connectionState = .notConfigured
            return
        }

        guard deviceSession.canUpdateActiveSession || deviceSession.canBeginSession else {
            connectionState = .failed(message: "Wait for the current connection operation to finish, then try again.")
            return
        }
        if deviceSession.canUpdateActiveSession {
            switch deviceSession.updateLocation(deviceTarget) {
            case .updated:
                var acceptedRecovery = recovery
                if let accepted = deviceSession.lastAcceptedLocation { acceptedRecovery.lastReportedLocation = accepted }
                prepareSessionRecord(acceptedRecovery, selected: selectedTarget, history: historyTarget)
                usageAnalytics.record(.activeLocationUpdated, enabled: sharesAnonymousUsageStatistics)
                return
            case .failed: return
            case .unavailable: break
            }
        }
        // Reserve the start before loading keys so pairing cannot change during the await.
        isPreparingLocationSession = true
        defer { isPreparingLocationSession = false }
        do {
            guard let pairingRecord = try await pairingService.pairingRecordData() else {
                pairingStatus = .notPaired
                connectionState = .notConfigured
                return
            }
            guard deviceSession.canBeginSession else {
                connectionState = .failed(message: "Wait for the current connection operation to finish, then try again.")
                return
            }
            switch recovery.kind {
            case .walkingRoute:
                switch recovery.mode ?? .walking {
                case .walking: pendingSessionAnalyticsEvent = .walkingStarted
                case .driving: pendingSessionAnalyticsEvent = .drivingStarted
                case .cycling: pendingSessionAnalyticsEvent = .cyclingStarted
                }
            case .joystick: pendingSessionAnalyticsEvent = .joystickStarted
            case .fixedLocation: pendingSessionAnalyticsEvent = .fixedLocationStarted
            }
            guard deviceSession.start(pairingRecord: pairingRecord, target: deviceTarget) else {
                pendingSessionAnalyticsEvent = nil
                return
            }
            prepareSessionRecord(recovery, selected: selectedTarget, history: historyTarget)
        } catch {
            pendingSessionAnalyticsEvent = nil
            connectionState = .failed(message: error.localizedDescription)
        }
    }

    private func prepareSessionRecord(_ recovery: SessionRecoveryRecord, selected: LocationTarget, history: LocationTarget) {
        selectedTarget = selected
        dismissInterruptedSessionRecovery()
        activeSessionRecovery = recovery
        if let data = try? JSONEncoder().encode(checkpoint(recovery)) { preferences.set(data, forKey: Self.activeSessionRecoveryKey) }
        lastRecoverySaveDate = nil
        dismissedResumeLocationID = nil
        preferences.removeObject(forKey: Self.dismissedResumeLocationKey)
        addToHistory(history)
    }

    func restoreRealLocationFromInterruptedSession() async {
        guard let recovery = interruptedSession else { return }
        guard !isPreparingLocationSession, !isRestoringInterruptedSession, !onDevicePairing.isRunning else {
            interruptedSessionError = "Wait for the current connection operation to finish, then try again."
            return
        }
        guard case .paired = pairingStatus else {
            interruptedSessionError = "Pair this iPhone before restoring its real location."
            return
        }

        guard deviceSession.canBeginSession else {
            interruptedSessionError = "Wait for the current connection operation to finish, then try again."
            return
        }
        interruptedSessionError = nil
        isRestoringInterruptedSession = true
        restorationReachedActiveSession = false

        do {
            guard let pairingRecord = try await pairingService.pairingRecordData() else {
                isRestoringInterruptedSession = false
                interruptedSessionError = "The saved pairing record is unavailable. Pair this iPhone again."
                return
            }
            guard deviceSession.restore(pairingRecord: pairingRecord, target: recovery.lastReportedLocation) else {
                isRestoringInterruptedSession = false
                interruptedSessionError = "The restore operation could not start. Wait for the connection to finish and try again."
                return
            }
        } catch {
            isRestoringInterruptedSession = false
            interruptedSessionError = error.localizedDescription
        }
    }

    func cancelInterruptedSessionRestoration() {
        guard isRestoringInterruptedSession else { return }
        deviceSession.stop()
    }

    func completeInterruptedSessionRestorationAfterMobileData() {
        guard isRestoringInterruptedSession else { return }
        deviceSession.dismissMobileDataGuidance()
    }

    func dismissInterruptedSessionRecovery() {
        interruptedSession = nil
        interruptedSessionError = nil
        preferences.removeObject(forKey: Self.activeSessionRecoveryKey)
    }

    func stopLocationSession() {
        deviceSession.stop()
    }

    func handleOpenURL(_ url: URL) {
        deviceSession.handleOpenURL(url)
    }

    func appBecameActive() {
        guard hasCompletedOnboarding else { return }
        usageAnalytics.recordActivation(enabled: sharesAnonymousUsageStatistics)
        usageAnalytics.reportInstallCountryIfNeeded()
        Task { await updateService.check() }
    }

    func removePairingRecord() async {
        guard !hasActiveOrPendingSession else {
            connectionState = .failed(message: "Stop and restore the location before removing pairing.")
            return
        }
        guard canModifyPairing else { return }
        onDevicePairing.reset()
        deviceSession.reset()
        do {
            try await pairingService.removeRecord()
            pairingStatus = .notPaired
            pairingOperationError = nil
            connectionState = .notConfigured
        } catch {
            pairingStatus = .failed(message: error.localizedDescription)
            connectionState = .failed(message: error.localizedDescription)
        }
    }

    private func addToHistory(_ target: LocationTarget) {
        locationHistory.removeAll { $0.id == target.id }
        locationHistory.insert(target, at: 0)
        locationHistory = Array(locationHistory.prefix(30))
        save(locationHistory, forKey: Self.historyKey)
    }

    private func applyDeviceSessionPhase(_ phase: DeviceSessionPhase) {
        switch phase {
        case .idle:
            pendingSessionAnalyticsEvent = nil
            if isRestoringInterruptedSession {
                let didRestore = deviceSession.lastStopWasConfirmed
                isRestoringInterruptedSession = false
                restorationReachedActiveSession = false
                if didRestore {
                    dismissInterruptedSessionRecovery()
                }
            }
            if deviceSession.lastStopWasConfirmed {
                clearActiveSessionRecovery()
            } else if let recovery = activeSessionRecovery {
                interruptedSession = recovery
            }
            if case .paired = pairingStatus {
                connectionState = .ready
            } else {
                connectionState = .notConfigured
            }
        case .openingLocalDevVPN, .discovering, .connecting, .stopping:
            connectionState = .connecting
        case .active(let target):
            pairingOperationError = nil
            if case .failed = onDevicePairing.phase, !onDevicePairing.isRunning {
                onDevicePairing.reset()
            }
            connectionState = .active
            if let event = pendingSessionAnalyticsEvent {
                usageAnalytics.record(event, enabled: sharesAnonymousUsageStatistics)
                pendingSessionAnalyticsEvent = nil
            }
            if !isRestoringInterruptedSession {
                persistActiveSessionRecovery(at: target)
            }
        case .failed(let message):
            pendingSessionAnalyticsEvent = nil
            connectionState = .failed(message: message)
            if isRestoringInterruptedSession {
                isRestoringInterruptedSession = false
                restorationReachedActiveSession = false
                interruptedSessionError = message
            } else if let recovery = activeSessionRecovery {
                interruptedSession = recovery
                interruptedSessionError = message
                if let data = try? JSONEncoder().encode(checkpoint(recovery)) {
                    preferences.set(data, forKey: Self.activeSessionRecoveryKey)
                }
            }
        }
    }

    private func persistActiveSessionRecovery(at target: LocationTarget) {
        guard var recovery = activeSessionRecovery else { return }
        let now = Date.now

        recovery.lastReportedLocation = target
        recovery.updatedAt = now
        activeSessionRecovery = recovery

        let shouldSave = lastRecoverySaveDate == nil
            || now.timeIntervalSince(lastRecoverySaveDate ?? .distantPast) >= 5
            || recovery.kind == .fixedLocation
        guard shouldSave, let data = try? JSONEncoder().encode(checkpoint(recovery)) else { return }
        preferences.set(data, forKey: Self.activeSessionRecoveryKey)
        lastRecoverySaveDate = now
    }

    private func clearActiveSessionRecovery() {
        guard activeSessionRecovery != nil else { return }
        activeSessionRecovery = nil
        lastRecoverySaveDate = nil
        preferences.removeObject(forKey: Self.activeSessionRecoveryKey)
    }

    private func save<T: Encodable>(_ locations: T, forKey key: String) {
        guard let data = try? JSONEncoder().encode(locations) else { return }
        preferences.set(data, forKey: key)
    }

    private static func locations(forKey key: String, in preferences: UserDefaults) -> [LocationTarget] {
        guard
            let data = preferences.data(forKey: key),
            let locations = try? JSONDecoder().decode([LocationTarget].self, from: data)
        else {
            return []
        }
        return locations
    }

    private static func recoveryRecord(in preferences: UserDefaults) -> SessionRecoveryRecord? {
        guard
            let data = preferences.data(forKey: Self.activeSessionRecoveryKey),
            let recovery = try? JSONDecoder().decode(SessionRecoveryRecord.self, from: data)
        else { return nil }
        return recovery
    }

    private static func initialUsageStatisticsPreference(
        in preferences: UserDefaults
    ) -> Bool {
        if preferences.object(forKey: Self.anonymousUsageStatisticsKey) != nil {
            return preferences.bool(forKey: Self.anonymousUsageStatisticsKey)
        }

        // A missing preference is never treated as consent. Existing saved
        // choices continue unchanged when the app is upgraded.
        return false
    }
}

enum PairingStatus: Equatable {
    case checking
    case importing
    case notPaired
    case paired(PairingRecordSummary)
    case failed(message: String)
}

enum ConnectionState: Equatable {
    case notConfigured
    case ready
    case connecting
    case active
    case failed(message: String)
}
