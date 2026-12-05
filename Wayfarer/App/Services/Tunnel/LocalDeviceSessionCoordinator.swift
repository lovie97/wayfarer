import BackgroundTasks
import Foundation
import Network
import Observation
import RoamPairingFFI
import UIKit

enum DeviceSessionPhase: Equatable {
    case idle
    case openingLocalDevVPN
    case discovering
    case connecting
    case active(LocationTarget)
    case stopping
    case failed(String)
}

enum MobileDataGuidance: Equatable {
    case connectionHelp
    case turnOff
    case turnBackOn
}

enum ActiveLocationUpdateResult: Equatable {
    case unavailable
    case updated
    case failed
}

enum DeviceSessionActivity {
    case connectionHelpShown
    case connectionRetried
    case recoveredSession
    case failure(stage: DeviceFailureStage, scheduler: DeviceSchedulerStatus)
}
enum DeviceFailureStage: String { case discovery, authentication, locationWrite, restoration, scheduler }
enum DeviceSchedulerStatus: String { case notRequested, registered, running, unavailable }

@MainActor
@Observable
final class LocalDeviceSessionCoordinator: NSObject {
    private struct PendingSession {
        let pairingRecord: Data
        let target: LocationTarget
        var restoreOnly = false
    }

    private struct RemotePairingService: Sendable {
        let port: UInt16
        let identifier: String
        let authTag: String
    }

    private static var taskIdentifierPrefix: String {
        BackgroundTaskIdentifier.prefix(for: "location")
    }

    private static let localDevVPNPeerAddress = "10.7.0.1"
    static let enableURL = URL(string: "localdevvpn://enable?scheme=wayfarer")!

    private(set) var phase: DeviceSessionPhase = .idle {
        didSet { onPhaseChange?(phase); refreshBackgroundActivity() }
    }
    private(set) var mobileDataGuidance: MobileDataGuidance? {
        didSet {
            if mobileDataGuidance == .connectionHelp, oldValue != .connectionHelp {
                onActivity?(.connectionHelpShown)
            }
        }
    }
    var onActivity: ((DeviceSessionActivity) -> Void)?

    var onPhaseChange: ((DeviceSessionPhase) -> Void)?
    var onAcceptedLocation: ((LocationTarget) -> Void)?
    var transformLocation: ((LocationTarget) -> LocationTarget)?
    private var routeActivity: RouteActivitySnapshot?
    private var lastActivityUpdate = Date.distantPast
    private var lastActivityStateKey = ""

#if DEBUG
    // Presentation fixture only: no worker, pairing, VPN or device command is started.
    func loadUITestSession(at target: LocationTarget) {
        guard ProcessInfo.processInfo.arguments.contains("--ui-testing") else { return }
        phase = .active(target)
    }
#endif

    func updateRouteActivity(_ activity: RouteActivitySnapshot?, force: Bool = false) {
        routeActivity = activity
        refreshBackgroundActivity(force: force)
    }
    private func refreshBackgroundActivity(force: Bool = false) {
        guard let backgroundTask, !backgroundTaskFinished else { return }
        if let routeActivity {
            backgroundTask.progress.totalUnitCount = 10_000
            let completed = routeActivity.completedUnits
            if backgroundTask.progress.completedUnitCount != completed { backgroundTask.progress.completedUnitCount = completed }
        } else {
            backgroundTask.progress.totalUnitCount = -1
            backgroundTask.progress.completedUnitCount = 0
        }
        let state: String
        switch phase {
        case .idle: state = "idle"
        case .openingLocalDevVPN, .discovering, .connecting: state = isReconnecting ? "reconnecting" : "connecting"
        case .active: state = routeActivity?.stateKey ?? "holding"
        case .stopping: state = "stopping"
        case .failed: state = "failed"
        }
        guard force || state != lastActivityStateKey || Date.now.timeIntervalSince(lastActivityUpdate) >= 10 else { return }
        lastActivityStateKey = state; lastActivityUpdate = .now
        let title: String
        let subtitle: String
        switch phase {
        case .active(let target):
            if let routeActivity {
                title = "Wayfarer · \(L10n.t(routeActivity.state == .running ? routeActivity.mode.title : routeActivity.stateTitle))"
                subtitle = routeActivity.subtitle()
            } else {
                title = "Wayfarer · \(L10n.t("Holding location"))"
                subtitle = target.name
            }
        case .stopping:
            title = "Wayfarer"; subtitle = L10n.t("Restoring this iPhone's real location.")
        case .openingLocalDevVPN, .discovering, .connecting:
            title = "Wayfarer"; subtitle = L10n.t(isReconnecting ? "Reconnecting…" : "Connecting…")
        case .failed:
            title = "Wayfarer"; subtitle = L10n.t("Connection interrupted")
        case .idle: return
        }
        backgroundTask.updateTitle(title, subtitle: subtitle)
    }

    private(set) var lastAcceptedLocation: LocationTarget?
    private(set) var acceptedUpdateCount: UInt64 = 0
    private(set) var lastWriteAt: Date?
    private(set) var lastStopWasConfirmed = false
    private(set) var restorationStatus = "No restoration requested"
    private(set) var isReconnecting = false
    private(set) var reconnectAttempt = 0
    private var reconnectTask: Task<Void, Never>?
    private var retryPolicy = ConnectionRetryPolicy()
    private var automaticRecoveryAllowed = false
    private var lastNativeAcceptedCount: UInt64 = 0
    private var acceptancePollingTask: Task<Void, Never>?
    private var submittedTargets: [String: LocationTarget] = [:]
    private var submissionKeys: [String] = []

    private let browser = NetServiceBrowser()
    private let wifiPathMonitor = NWPathMonitor(requiredInterfaceType: .wifi)
    private let wifiPathMonitorQueue = DispatchQueue(
        label: "app.wayfarer.location.wifi-path",
        qos: .utility
    )
    private let serviceProbeQueue = DispatchQueue(
        label: "app.wayfarer.location.service-probe",
        qos: .userInitiated
    )
    private var discoveredServices: [NetService] = []
    private var discoveryTimeout: Task<Void, Never>?
    private var automaticDiscoveryTask: Task<Void, Never>?
    private var networkDecisionTask: Task<Void, Never>?
    private var mobileDataDiscoveryLoopTask: Task<Void, Never>?
    private var mobileDataGuidanceDelay: Task<Void, Never>?
    private var localDevVPNProbeTask: Task<Void, Never>?
    private var localDevVPNReturnTimeout: Task<Void, Never>?
    private var pendingSession: PendingSession?
    private var resolvedService: RemotePairingService?
    private var sawNonMatchingService = false
    private var isDiscoveringServices = false
    private var hasRequestedLocalDevVPNThisAttempt = false
    private var wifiPathStatusIsKnown = false
    private var isWiFiPathSatisfied = false
    private var isMobileDataStartupMode = false
    private var serviceProbeConnection: NWConnection?
    private var serviceProbeTimeout: Task<Void, Never>?
    private var serviceProbeRetryTask: Task<Void, Never>?
    private var serviceProbeAttemptCount = 0

    private var activeSession: OpaquePointer?
    private var activeRunIdentifier: UUID?
    private var submittedTaskIdentifier: String?
    private var backgroundTask: BGContinuedProcessingTask?
    private var backgroundProgressTask: Task<Void, Never>?
    private var backgroundTaskFinished = true
    private var workerIsRunning = false
    private var cancellationRequested = false
    private var pendingFailureMessage: String?

    override init() {
        super.init()
        browser.delegate = self
        browser.includesPeerToPeer = true
        wifiPathMonitor.pathUpdateHandler = { [weak self] path in
            let isSatisfied = path.status == .satisfied
            Task { @MainActor [weak self] in
                self?.wifiPathStatusIsKnown = true
                self?.isWiFiPathSatisfied = isSatisfied
            }
        }
        wifiPathMonitor.start(queue: wifiPathMonitorQueue)
    }

    var isBusy: Bool {
        switch phase {
        case .openingLocalDevVPN, .discovering, .connecting, .stopping:
            true
        case .idle, .active, .failed:
            false
        }
    }

    var canBeginSession: Bool { !workerIsRunning && !isBusy }
    var canUpdateActiveSession: Bool {
        guard case .active = phase else { return false }
        return workerIsRunning && activeSession != nil && !cancellationRequested && pendingSession?.restoreOnly == false
    }

    @discardableResult
    func start(pairingRecord: Data, target: LocationTarget) -> Bool {
        begin(pairingRecord: pairingRecord, target: target, restoreOnly: false)
    }

    /// Reconnects solely to clear an interrupted simulation. Never reapplies its checkpoint.
    @discardableResult
    func restore(pairingRecord: Data, target: LocationTarget) -> Bool {
        begin(pairingRecord: pairingRecord, target: target, restoreOnly: true)
    }

    private func begin(pairingRecord: Data, target: LocationTarget, restoreOnly: Bool) -> Bool {
        guard canBeginSession else { return false }
        reconnectTask?.cancel()
        reconnectTask = nil
        retryPolicy = ConnectionRetryPolicy()
        reconnectAttempt = 0
        isReconnecting = false
        automaticRecoveryAllowed = !restoreOnly
        lastNativeAcceptedCount = 0
        lastStopWasConfirmed = false
        restorationStatus = restoreOnly ? "Connecting to restore real location" : "No restoration requested"
        lastAcceptedLocation = nil
        acceptedUpdateCount = 0
        lastWriteAt = nil
        submittedTargets.removeAll()
        submissionKeys.removeAll()

#if targetEnvironment(simulator)
        phase = .failed("A real iPhone is required to start a location session.")
        return false
#else
        cancellationRequested = false
        pendingFailureMessage = nil
        mobileDataGuidance = nil
        hasRequestedLocalDevVPNThisAttempt = false
        isMobileDataStartupMode = false
        pendingSession = PendingSession(pairingRecord: pairingRecord, target: target, restoreOnly: restoreOnly)
        resolvedService = nil
        phase = .discovering
        routeStartupForCurrentNetwork()
        return true
#endif
    }

    func handleOpenURL(_ url: URL) {
        guard url.scheme?.lowercased() == "wayfarer" else { return }
        guard pendingSession != nil else { return }
        guard phase == .openingLocalDevVPN || phase == .discovering else { return }

        localDevVPNReturnTimeout?.cancel()
        localDevVPNReturnTimeout = nil
        guard mobileDataGuidance != .turnOff else { return }
        if isMobileDataStartupMode {
            enterMobileDataGuidance()
        } else {
            beginDiscovery(showConnectionHelpIfUnavailable: true)
        }
    }

    @discardableResult
    func updateLocation(_ target: LocationTarget) -> ActiveLocationUpdateResult {
        guard
            workerIsRunning,
            case .active = phase,
            let activeSession,
            let pendingSession
        else { return .unavailable }

        guard !cancellationRequested, !pendingSession.restoreOnly else { return .unavailable }
        let wireTarget = transformLocation?(target) ?? target
        rememberSubmission(wireTarget: wireTarget, displayTarget: target)
        guard rc_location_session_update(activeSession, wireTarget.latitude, wireTarget.longitude) == 0 else {
            fail("Wayfarer could not update the active location.")
            return .failed
        }

        self.pendingSession = PendingSession(
            pairingRecord: pendingSession.pairingRecord,
            target: target
        )
        // This only queued the latest coordinate. The native snapshot advances
        // phase/checkpoints after a successful developer-service reply.
        return .updated
    }

    func openLocalDevVPN() {
#if !targetEnvironment(simulator)
        if pendingSession != nil, !workerIsRunning {
            openLocalDevVPNForPendingSession()
            return
        }

        UIApplication.shared.open(Self.enableURL) { [weak self] opened in
            guard !opened else { return }
            Task { @MainActor in
                self?.fail("Install LocalDevVPN before starting a location session.")
            }
        }
#endif
    }

    func dismissMobileDataGuidance() {
        mobileDataGuidance = nil
    }

    func confirmMobileDataIsOff() {
        guard mobileDataGuidance == .turnOff, pendingSession != nil else { return }
        automaticDiscoveryTask?.cancel()
        mobileDataDiscoveryLoopTask?.cancel()
        mobileDataDiscoveryLoopTask = nil
        automaticDiscoveryTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(750))
            guard !Task.isCancelled, let self else { return }
            self.automaticDiscoveryTask = nil
            self.startMobileDataDiscoveryLoop()
        }
    }

    func useMobileDataGuidance() {
        guard mobileDataGuidance == .connectionHelp, pendingSession != nil else { return }
        isMobileDataStartupMode = true
        enterMobileDataGuidance()
    }

    func retryConnection() {
        guard mobileDataGuidance == .connectionHelp, pendingSession != nil else { return }
        onActivity?(.connectionRetried)
        mobileDataGuidance = nil
        resolvedService = nil
        beginDiscovery(showConnectionHelpIfUnavailable: true)
    }

    func appDidBecomeActive() {
        if
            phase == .openingLocalDevVPN,
            pendingSession != nil,
            !workerIsRunning
        {
            automaticDiscoveryTask?.cancel()
            automaticDiscoveryTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(900))
                guard
                    !Task.isCancelled,
                    let self,
                    self.pendingSession != nil,
                    self.phase == .openingLocalDevVPN,
                    !self.workerIsRunning
                else { return }

                self.automaticDiscoveryTask = nil
                if self.isMobileDataStartupMode {
                    self.enterMobileDataGuidance()
                } else {
                    self.beginDiscovery(showConnectionHelpIfUnavailable: true)
                }
            }
            return
        }

        guard mobileDataGuidance == .turnOff else { return }
        startMobileDataDiscoveryLoop()
    }

    func stop() {
        let wasReconnecting = isReconnecting
        automaticRecoveryAllowed = false
        isReconnecting = false
        reconnectTask?.cancel()
        reconnectTask = nil
        mobileDataGuidance = nil
        if wasReconnecting, !workerIsRunning, let pendingSession, let checkpoint = lastAcceptedLocation {
            // The disconnected simulation may still exist. A user Stop here
            // reconnects solely to clear it instead of discarding its identity.
            cancellationRequested = false
            cleanupDiscovery()
            resolvedService = nil
            self.pendingSession = PendingSession(pairingRecord: pendingSession.pairingRecord, target: checkpoint, restoreOnly: true)
            restorationStatus = "Connecting to restore real location"
            beginDiscovery(showConnectionHelpIfUnavailable: true)
            return
        }
        switch phase {
        case .idle:
            return
        case .openingLocalDevVPN, .discovering:
            cancellationRequested = true
            cleanupDiscovery()
            clearPendingSession()
            phase = .idle
            finishBackgroundTask(success: false)
        case .connecting, .active:
            cancellationRequested = true
            restorationStatus = "Waiting for the iPhone to clear simulation"
            phase = .stopping
            if let activeSession {
                rc_location_session_cancel(activeSession)
            } else if let submittedTaskIdentifier {
                BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: submittedTaskIdentifier)
                clearPendingSession()
                phase = .idle
            }
        case .stopping:
            break
        case .failed:
            if workerIsRunning, let activeSession {
                cancellationRequested = true
                phase = .stopping
                rc_location_session_cancel(activeSession)
            } else if lastStopWasConfirmed || lastAcceptedLocation == nil {
                clearPendingSession()
                phase = .idle
            }
            // A failed session that may still be simulated must be explicitly
            // reconnected through restore(); clearing UI state is not restoration.
        }
    }

    func reset() {
        stop()
        if !workerIsRunning {
            clearPendingSession()
            phase = .idle
        }
    }

    private func beginDiscovery(
        reportTimeout: Bool = true,
        openLocalDevVPNIfUnavailable: Bool = false,
        showConnectionHelpIfUnavailable: Bool = false
    ) {
        cleanupDiscovery()
        sawNonMatchingService = false
        isDiscoveringServices = true
        phase = .discovering
        browser.delegate = self
        browser.searchForServices(ofType: "_remotepairing._tcp.", inDomain: "local.")

        if showConnectionHelpIfUnavailable {
            mobileDataGuidanceDelay = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(5))
                guard
                    !Task.isCancelled,
                    let self,
                    self.pendingSession != nil,
                    self.phase == .discovering,
                    !self.workerIsRunning,
                    self.resolvedService == nil
                else { return }
                self.mobileDataGuidance = .connectionHelp
            }
        }

        if openLocalDevVPNIfUnavailable {
            localDevVPNProbeTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(2.5))
                guard
                    !Task.isCancelled,
                    let self,
                    self.pendingSession != nil,
                    self.phase == .discovering,
                    !self.workerIsRunning,
                    self.resolvedService == nil
                else { return }

                self.localDevVPNProbeTask = nil
                self.openLocalDevVPNForPendingSession()
            }
        }

        if reportTimeout {
            discoveryTimeout = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(self?.isReconnecting == true ? 8 : 30))
                guard !Task.isCancelled, let self, self.phase == .discovering else { return }
                if self.sawNonMatchingService {
                    self.fail(
                        "Wayfarer found an outdated device announcement. Toggle LocalDevVPN off and on, then try again."
                    )
                } else {
                    self.fail(
                        "Wayfarer could not find this iPhone through LocalDevVPN. Check that the tunnel is enabled and try again."
                    )
                }
            }
        }
    }

    private func resolve(_ service: NetService) {
        service.delegate = self
        service.includesPeerToPeer = true
        service.schedule(in: .main, forMode: .common)
        service.resolve(withTimeout: 8)
        discoveredServices.append(service)
    }

    private func useResolvedService(_ service: NetService) {
        guard phase == .discovering else { return }
        guard service.port > 0, service.port <= Int(UInt16.max) else { return }
        guard
            let txtData = service.txtRecordData(),
            let identifierData = NetService.dictionary(fromTXTRecord: txtData)["identifier"],
            let authTagData = NetService.dictionary(fromTXTRecord: txtData)["authTag"]
        else { return }

        let identifier = String(decoding: identifierData, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let authTag = String(decoding: authTagData, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !identifier.isEmpty, !authTag.isEmpty else { return }
        guard let pairingRecord = pendingSession?.pairingRecord else { return }

        let matchesPairedDevice = pairingRecord.withUnsafeBytes { recordBytes in
            guard let recordBaseAddress = recordBytes.bindMemory(to: UInt8.self).baseAddress else {
                return false
            }

            return identifier.withCString { serviceIdentifier in
                authTag.withCString { authTag in
                    rc_pairing_record_matches_service(
                        recordBaseAddress,
                        pairingRecord.count,
                        serviceIdentifier,
                        authTag
                    ) == 1
                }
            }
        }

        guard matchesPairedDevice else {
            sawNonMatchingService = true
            service.startMonitoring()
            return
        }

        guard serviceProbeConnection == nil, serviceProbeRetryTask == nil else { return }
        verifyServiceIsReachable(RemotePairingService(
            port: UInt16(service.port),
            identifier: identifier,
            authTag: authTag
        ))
    }

    private func submitLocationTask() {
        guard let pendingSession, resolvedService != nil else {
            fail("Wayfarer could not prepare the selected location.")
            return
        }

        phase = .connecting
        // Reuse the live continued task so an interruption while backgrounded
        // does not require starting a new foreground-only task.
        if backgroundTask != nil, !backgroundTaskFinished {
            runNativeLocationSession()
            return
        }
        let identifier = "\(Self.taskIdentifierPrefix).\(UUID().uuidString)"
        let wasRegistered = BGTaskScheduler.shared.register(
            forTaskWithIdentifier: identifier,
            using: .main
        ) { [weak self] task in
            guard let task = task as? BGContinuedProcessingTask else {
                task.setTaskCompleted(success: false)
                return
            }

            MainActor.assumeIsolated {
                guard let self else {
                    task.setTaskCompleted(success: false)
                    return
                }
                self.beginLocationSession(with: task)
            }
        }

        guard wasRegistered else {
            onActivity?(.failure(stage: .scheduler, scheduler: .unavailable))
            fail("iOS could not prepare the location session. Close Wayfarer, reopen it, and try again.")
            return
        }

        submittedTaskIdentifier = identifier
        let request = BGContinuedProcessingTaskRequest(
            identifier: identifier,
            title: "Wayfarer",
            subtitle: String(format: L10n.t("Connecting to %@…"), pendingSession.target.name)
        )
        request.strategy = .fail

        Task {
            guard self.submittedTaskIdentifier == identifier, self.phase == .connecting else { return }
            do {
                try BGTaskScheduler.shared.submit(request)
            } catch {
                guard self.submittedTaskIdentifier == identifier else { return }
                self.onActivity?(.failure(stage: .scheduler, scheduler: .unavailable))
                BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
                self.submittedTaskIdentifier = nil
                self.resolvedService = nil
                if self.isReconnecting {
                    self.fail("iOS could not restart the developer connection. Return to Wayfarer and retry.")
                    return
                }
                if self.isMobileDataStartupMode {
                    self.enterMobileDataGuidance()
                } else if self.hasRequestedLocalDevVPNThisAttempt {
                    self.phase = .discovering
                    self.mobileDataGuidance = .connectionHelp
                } else {
                    self.openLocalDevVPNForPendingSession()
                }
            }
        }
    }

    private func beginLocationSession(with task: BGContinuedProcessingTask) {
        guard phase == .connecting, !workerIsRunning, task.identifier == submittedTaskIdentifier else {
            task.setTaskCompleted(success: false)
            return
        }

        backgroundTask = task
        backgroundTaskFinished = false
        task.progress.totalUnitCount = routeActivity == nil ? -1 : 10_000
        task.progress.completedUnitCount = routeActivity?.completedUnits ?? 0
        let taskIdentifier = task.identifier
        task.expirationHandler = { [weak self] in
            Task { @MainActor in
                guard let self, self.backgroundTask?.identifier == taskIdentifier else { return }
                self.locationTaskExpired()
            }
        }
        startBackgroundProgress(for: task)

        runNativeLocationSession()
    }

    private func startBackgroundProgress(for task: BGContinuedProcessingTask) {
        backgroundProgressTask?.cancel()
        backgroundProgressTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                guard
                    !Task.isCancelled,
                    let self,
                    self.backgroundTask === task,
                    !self.backgroundTaskFinished
                else { return }

                self.refreshBackgroundActivity()
                // Open-ended location holding has no pretend trip percentage.
                // Route progress changes only when the phone accepts a coordinate.
            }
        }
    }

    private func runNativeLocationSession() {
        guard let pendingSession, let resolvedService else {
            fail("Wayfarer lost the location session details.")
            return
        }
        guard let session = rc_location_session_create() else {
            fail("Wayfarer could not start its location engine.")
            return
        }

        let runIdentifier = UUID()
        activeRunIdentifier = runIdentifier
        activeSession = session
        workerIsRunning = true
        lastNativeAcceptedCount = 0

        let sessionBits = UInt(bitPattern: session)
        let contextBits = UInt(bitPattern: Unmanaged.passRetained(self).toOpaque())
        let pairingRecord = pendingSession.pairingRecord
        let target = pendingSession.target
        let wireTarget = transformLocation?(target) ?? target
        rememberSubmission(wireTarget: wireTarget, displayTarget: target)
        if pendingSession.restoreOnly { rc_location_session_set_restore_only(session) }
        startAcceptancePolling()
        let peerAddressString = Self.localDevVPNPeerAddress

        DispatchQueue.global(qos: .userInitiated).async {
            guard
                let session = OpaquePointer(bitPattern: sessionBits),
                let context = UnsafeMutableRawPointer(bitPattern: contextBits)
            else { return }

            var result = RCLocationResult()
            let returnCode = pairingRecord.withUnsafeBytes { recordBytes in
                guard let recordBaseAddress = recordBytes.bindMemory(to: UInt8.self).baseAddress else {
                    return Int32(-1)
                }

                return peerAddressString.withCString { peerAddress in
                    resolvedService.identifier.withCString { serviceIdentifier in
                        resolvedService.authTag.withCString { authTag in
                            rc_location_session_run(
                                session,
                                recordBaseAddress,
                                pairingRecord.count,
                                peerAddress,
                                resolvedService.port,
                                serviceIdentifier,
                                authTag,
                                wireTarget.latitude,
                                wireTarget.longitude,
                                locationStartedCallback,
                                context,
                                &result
                            )
                        }
                    }
                }
            }

            let outcome = NativeLocationOutcome(result: result, returnCode: returnCode)
            rc_location_result_destroy(&result)

            DispatchQueue.main.async {
                if let session = OpaquePointer(bitPattern: sessionBits) {
                    rc_location_session_destroy(session)
                }
                let coordinator = Unmanaged<LocalDeviceSessionCoordinator>
                    .fromOpaque(context)
                    .takeRetainedValue()
                coordinator.nativeLocationFinished(outcome, runIdentifier: runIdentifier)
            }
        }
    }

    fileprivate func nativeLocationStarted() {
        guard workerIsRunning, !cancellationRequested, pendingSession?.target != nil else { return }
        mobileDataDiscoveryLoopTask?.cancel()
        mobileDataDiscoveryLoopTask = nil
        readAcceptedLocation()
        if mobileDataGuidance == .turnOff {
            mobileDataGuidance = .turnBackOn
        }
        refreshBackgroundActivity(force: true)
    }

    private func nativeLocationFinished(
        _ outcome: NativeLocationOutcome,
        runIdentifier: UUID
    ) {
        guard activeRunIdentifier == runIdentifier else { return }

        activeRunIdentifier = nil
        activeSession = nil
        workerIsRunning = false
        acceptancePollingTask?.cancel()
        acceptancePollingTask = nil
        lastStopWasConfirmed = outcome.restorationConfirmed
        if lastStopWasConfirmed { restorationStatus = "Simulation cleared; waiting for a fresh real location" }

        if let pendingFailureMessage {
            self.pendingFailureMessage = nil
            mobileDataGuidance = nil
            clearPendingSession()
            phase = .failed(pendingFailureMessage)
            finishBackgroundTask(success: false)
            return
        }

        if cancellationRequested {
            cancellationRequested = false
            clearPendingSession()
            if outcome.restorationConfirmed || (!outcome.locationApplied && outcome.message == "The location session was stopped.") {
                phase = .idle
                finishBackgroundTask(success: true)
            } else {
                restorationStatus = "Restoration not confirmed"
                phase = .failed(outcome.message ?? "Restoration was not confirmed. Reconnect and retry Stop & Restore.")
                finishBackgroundTask(success: false)
            }
            return
        }

        switch outcome.result {
        case .success:
            mobileDataGuidance = nil
            clearPendingSession()
            phase = .idle
            finishBackgroundTask(success: true)
        case .failure(let message):
            let stage: DeviceFailureStage = pendingSession?.restoreOnly == true ? .restoration
                : (message.localizedCaseInsensitiveContains("pairing") ? .authentication : .locationWrite)
            onActivity?(.failure(stage: stage, scheduler: schedulerStatus))
            if scheduleAutomaticReconnect(after: message) { return }
            if isReconnecting {
                isReconnecting = false
                automaticRecoveryAllowed = false
                mobileDataGuidance = nil
                clearPendingSession()
                restorationStatus = "Connection recovery stopped; restoration not confirmed"
                phase = .failed("The connection could not be recovered. Resume the session or restore the real location.")
                finishBackgroundTask(success: false)
                return
            }
            if outcome.locationApplied { restorationStatus = "Interrupted; restoration not confirmed" }
            if isRecoverableTunnelConnectionFailure(message) {
                resolvedService = nil
                finishBackgroundTask(success: false)
                if isMobileDataStartupMode {
                    enterMobileDataGuidance()
                } else if hasRequestedLocalDevVPNThisAttempt {
                    phase = .discovering
                    mobileDataGuidance = .connectionHelp
                } else {
                    openLocalDevVPNForPendingSession()
                }
                return
            }

            mobileDataGuidance = nil
            clearPendingSession()
            phase = .failed(message)
            finishBackgroundTask(success: false)
        }
    }

    private func locationTaskExpired() {
        onActivity?(.failure(stage: .scheduler, scheduler: .unavailable))
        automaticRecoveryAllowed = false
        isReconnecting = false
        reconnectTask?.cancel()
        reconnectTask = nil
        cancellationRequested = true
        pendingFailureMessage = nil
        restorationStatus = "iOS ended background execution; attempting restoration"
        mobileDataGuidance = nil
        phase = .stopping

        if let activeSession {
            rc_location_session_cancel(activeSession)
        } else {
            clearPendingSession()
            phase = .idle
            finishBackgroundTask(success: false)
        }

        // Completion is reported by the native clear outcome, not by expiry itself.
    }

    private func fail(_ message: String) {
        onActivity?(.failure(stage: pendingSession?.restoreOnly == true ? .restoration : .discovery, scheduler: schedulerStatus))
        if isReconnecting, !workerIsRunning, scheduleAutomaticReconnect(after: message) { return }
        if isReconnecting { automaticRecoveryAllowed = false; isReconnecting = false }
        localDevVPNReturnTimeout?.cancel()
        localDevVPNReturnTimeout = nil
        mobileDataGuidance = nil
        cleanupDiscovery()

        if workerIsRunning, let activeSession {
            pendingFailureMessage = message
            cancellationRequested = true
            automaticRecoveryAllowed = false
            // Keep recovery/start controls unavailable until native callbacks
            // have finished and the pointer is no longer in use.
            phase = .stopping
            rc_location_session_cancel(activeSession)
        } else {
            clearPendingSession()
            phase = .failed(message)
            finishBackgroundTask(success: false)
        }
    }

    @discardableResult
    private func scheduleAutomaticReconnect(after message: String) -> Bool {
        let eligible = automaticRecoveryAllowed && !cancellationRequested
            && pendingSession?.restoreOnly == false && lastAcceptedLocation != nil
            && ConnectionRetryPolicy.isTransient(message)
        guard let delay = retryPolicy.nextDelay(eligible: eligible, now: ProcessInfo.processInfo.systemUptime),
              let previous = pendingSession, let checkpoint = lastAcceptedLocation else { return false }
        reconnectTask?.cancel()
        cleanupDiscovery()
        resolvedService = nil
        // Never replay unacknowledged points that accumulated before disconnect.
        pendingSession = PendingSession(pairingRecord: previous.pairingRecord, target: checkpoint)
        submittedTargets.removeAll()
        submissionKeys.removeAll()
        isReconnecting = true
        reconnectAttempt = retryPolicy.attempts
        mobileDataGuidance = nil
        restorationStatus = "Connection interrupted; retrying from the last accepted location"
        phase = .discovering
        reconnectTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled, let self, self.automaticRecoveryAllowed,
                  self.isReconnecting, !self.workerIsRunning else { return }
            self.reconnectTask = nil
            guard self.retryPolicy.isWithinWindow(now: ProcessInfo.processInfo.systemUptime) else {
                self.automaticRecoveryAllowed = false
                self.fail("Automatic recovery expired. Resume the session or restore the real location.")
                return
            }
            self.beginDiscovery()
        }
        return true
    }

    private func coordinateKey(_ latitude: Double, _ longitude: Double) -> String {
        "\(latitude.bitPattern):\(longitude.bitPattern)"
    }

    private func rememberSubmission(wireTarget: LocationTarget, displayTarget: LocationTarget) {
        let key = coordinateKey(wireTarget.latitude, wireTarget.longitude)
        if submittedTargets[key] == nil { submissionKeys.append(key) }
        submittedTargets[key] = displayTarget
        while submissionKeys.count > 128 {
            submittedTargets.removeValue(forKey: submissionKeys.removeFirst())
        }
    }

    private func startAcceptancePolling() {
        acceptancePollingTask?.cancel()
        acceptancePollingTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, self.workerIsRunning else { return }
                self.readAcceptedLocation()
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    private func readAcceptedLocation() {
        guard let activeSession, workerIsRunning, !cancellationRequested else { return }
        var latitude = 0.0
        var longitude = 0.0
        let count = rc_location_session_accepted(activeSession, &latitude, &longitude)
        guard count > lastNativeAcceptedCount,
              let target = submittedTargets[coordinateKey(latitude, longitude)] else { return }
        acceptedUpdateCount += count - lastNativeAcceptedCount
        lastNativeAcceptedCount = count
        let wasReconnecting = isReconnecting
        isReconnecting = false
        reconnectTask?.cancel()
        reconnectTask = nil
        lastAcceptedLocation = target
        lastWriteAt = .now
        phase = .active(target)
        onAcceptedLocation?(target)
        if wasReconnecting { onActivity?(.recoveredSession) }
    }

    private var schedulerStatus: DeviceSchedulerStatus {
        if backgroundTask != nil, !backgroundTaskFinished { return .running }
        if submittedTaskIdentifier != nil { return .registered }
        return .notRequested
    }

    private func cleanupDiscovery() {
        isDiscoveringServices = false
        cleanupServiceProbe()
        discoveryTimeout?.cancel()
        discoveryTimeout = nil
        mobileDataGuidanceDelay?.cancel()
        mobileDataGuidanceDelay = nil
        localDevVPNProbeTask?.cancel()
        localDevVPNProbeTask = nil
        browser.stop()

        for service in discoveredServices {
            service.stopMonitoring()
            service.stop()
            service.remove(from: .main, forMode: .common)
            service.delegate = nil
        }
        discoveredServices = []
    }

    private func verifyServiceIsReachable(_ service: RemotePairingService) {
        guard
            phase == .discovering,
            pendingSession != nil,
            serviceProbeConnection == nil
        else { return }
        guard let port = NWEndpoint.Port(rawValue: service.port) else {
            handleServiceProbeResult(false, service: service)
            return
        }

        serviceProbeAttemptCount += 1
        let connection = NWConnection(
            host: NWEndpoint.Host(Self.localDevVPNPeerAddress),
            port: port,
            using: .tcp
        )
        serviceProbeConnection = connection
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let connection else { return }
            switch state {
            case .ready:
                Task { @MainActor [weak self] in
                    self?.finishServiceProbe(connection, service: service, reachable: true)
                }
            case .failed, .cancelled:
                Task { @MainActor [weak self] in
                    self?.finishServiceProbe(connection, service: service, reachable: false)
                }
            case .setup, .waiting, .preparing:
                break
            @unknown default:
                break
            }
        }

        serviceProbeTimeout = Task { @MainActor [weak self, weak connection] in
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled, let self, let connection else { return }
            self.finishServiceProbe(connection, service: service, reachable: false)
        }
        connection.start(queue: serviceProbeQueue)
    }

    private func finishServiceProbe(
        _ connection: NWConnection,
        service: RemotePairingService,
        reachable: Bool
    ) {
        guard serviceProbeConnection === connection else { return }
        serviceProbeConnection = nil
        serviceProbeTimeout?.cancel()
        serviceProbeTimeout = nil
        connection.stateUpdateHandler = nil
        connection.cancel()
        handleServiceProbeResult(reachable, service: service)
    }

    private func handleServiceProbeResult(
        _ reachable: Bool,
        service: RemotePairingService
    ) {
        guard phase == .discovering, pendingSession != nil else { return }

        if reachable {
            serviceProbeAttemptCount = 0
            resolvedService = service
            mobileDataDiscoveryLoopTask?.cancel()
            mobileDataDiscoveryLoopTask = nil
            if mobileDataGuidance == .connectionHelp {
                mobileDataGuidance = nil
            }
            cleanupDiscovery()
            submitLocationTask()
            return
        }

        if isReconnecting {
            fail("The local developer connection is not reachable yet.")
            return
        }
        if isMobileDataStartupMode {
            serviceProbeAttemptCount = 0
            return
        }

        if !hasRequestedLocalDevVPNThisAttempt {
            serviceProbeAttemptCount = 0
            openLocalDevVPNForPendingSession()
            return
        }

        guard serviceProbeAttemptCount < 3 else {
            serviceProbeAttemptCount = 0
            mobileDataGuidance = .connectionHelp
            return
        }

        serviceProbeRetryTask?.cancel()
        serviceProbeRetryTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(650))
            guard !Task.isCancelled, let self else { return }
            self.serviceProbeRetryTask = nil
            self.verifyServiceIsReachable(service)
        }
    }

    private func cleanupServiceProbe() {
        serviceProbeTimeout?.cancel()
        serviceProbeTimeout = nil
        serviceProbeRetryTask?.cancel()
        serviceProbeRetryTask = nil
        serviceProbeConnection?.stateUpdateHandler = nil
        serviceProbeConnection?.cancel()
        serviceProbeConnection = nil
        serviceProbeAttemptCount = 0
    }

    private func clearPendingSession() {
        reconnectTask?.cancel()
        reconnectTask = nil
        isReconnecting = false
        automaticRecoveryAllowed = false
        automaticDiscoveryTask?.cancel()
        automaticDiscoveryTask = nil
        networkDecisionTask?.cancel()
        networkDecisionTask = nil
        mobileDataDiscoveryLoopTask?.cancel()
        mobileDataDiscoveryLoopTask = nil
        localDevVPNReturnTimeout?.cancel()
        localDevVPNReturnTimeout = nil
        cleanupDiscovery()
        pendingSession = nil
        resolvedService = nil
        submittedTaskIdentifier = nil
        hasRequestedLocalDevVPNThisAttempt = false
        isMobileDataStartupMode = false
    }

    private func finishBackgroundTask(success: Bool) {
        guard !backgroundTaskFinished else { return }
        backgroundTaskFinished = true
        backgroundProgressTask?.cancel()
        backgroundProgressTask = nil
        backgroundTask?.setTaskCompleted(success: success)
        backgroundTask = nil
        routeActivity = nil
        lastActivityStateKey = ""
        lastActivityUpdate = .distantPast
        submittedTaskIdentifier = nil
    }

    private func isRecoverableTunnelConnectionFailure(_ message: String) -> Bool {
        message.localizedCaseInsensitiveContains("through LocalDevVPN")
            || message.localizedCaseInsensitiveContains("make the iPhone connection available")
            || message.localizedCaseInsensitiveContains("open the secure device tunnel")
    }

    private func routeStartupForCurrentNetwork() {
        networkDecisionTask?.cancel()
        networkDecisionTask = nil
        mobileDataGuidance = nil

        if wifiPathStatusIsKnown {
            if isWiFiPathSatisfied {
                beginDiscovery(openLocalDevVPNIfUnavailable: true)
            } else {
                isMobileDataStartupMode = true
                openLocalDevVPNForPendingSession()
            }
            return
        }

        networkDecisionTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            guard
                !Task.isCancelled,
                let self,
                self.pendingSession != nil,
                !self.workerIsRunning
            else { return }

            self.networkDecisionTask = nil
            if self.wifiPathStatusIsKnown, !self.isWiFiPathSatisfied {
                self.isMobileDataStartupMode = true
                self.openLocalDevVPNForPendingSession()
            } else {
                self.beginDiscovery(openLocalDevVPNIfUnavailable: true)
            }
        }
    }

    private func enterMobileDataGuidance() {
        guard pendingSession != nil, !workerIsRunning else { return }
        cleanupDiscovery()
        phase = .discovering
        mobileDataGuidance = .turnOff
        startMobileDataDiscoveryLoop()
    }

    private func startMobileDataDiscoveryLoop() {
        guard
            isMobileDataStartupMode,
            mobileDataGuidance == .turnOff,
            pendingSession != nil,
            !workerIsRunning
        else { return }

        mobileDataDiscoveryLoopTask?.cancel()
        mobileDataDiscoveryLoopTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard
                    let self,
                    self.isMobileDataStartupMode,
                    self.mobileDataGuidance == .turnOff,
                    self.pendingSession != nil,
                    !self.workerIsRunning
                else { return }

                self.resolvedService = nil
                self.beginDiscovery(reportTimeout: false)
                try? await Task.sleep(for: .seconds(4))
            }
        }
    }

    private func openLocalDevVPNForPendingSession() {
#if !targetEnvironment(simulator)
        guard pendingSession != nil, !workerIsRunning else { return }
        cleanupDiscovery()
        mobileDataGuidance = nil
        hasRequestedLocalDevVPNThisAttempt = true
        phase = .openingLocalDevVPN

        UIApplication.shared.open(Self.enableURL) { [weak self] opened in
            guard !opened else { return }
            Task { @MainActor in
                self?.fail("Install LocalDevVPN before starting a location session.")
            }
        }
#endif
    }

}

extension LocalDeviceSessionCoordinator: NetServiceBrowserDelegate, NetServiceDelegate {
    nonisolated func netServiceBrowser(
        _ browser: NetServiceBrowser,
        didFind service: NetService,
        moreComing: Bool
    ) {
        MainActor.assumeIsolated {
            resolve(service)
        }
    }

    nonisolated func netServiceBrowser(
        _ browser: NetServiceBrowser,
        didNotSearch errorDict: [String: NSNumber]
    ) {
        MainActor.assumeIsolated {
            fail("Local Network access is required to find this iPhone.")
        }
    }

    nonisolated func netServiceDidResolveAddress(_ sender: NetService) {
        MainActor.assumeIsolated {
            useResolvedService(sender)
        }
    }

    nonisolated func netService(_ sender: NetService, didUpdateTXTRecord data: Data) {
        MainActor.assumeIsolated {
            useResolvedService(sender)
        }
    }
}

private struct NativeLocationOutcome: Sendable {
    enum Result: Sendable { case success; case failure(String) }
    let result: Result
    let restorationConfirmed: Bool
    let locationApplied: Bool
    var message: String? { if case .failure(let message) = result { return message }; return nil }

    init(result: RCLocationResult, returnCode: Int32) {
        restorationConfirmed = result.restoration_confirmed != 0
        locationApplied = result.location_applied != 0
        if returnCode == 0 { self.result = .success; return }
        let message = result.error_message.map { String(cString: $0) } ?? ""
        self.result = .failure(message.isEmpty ? "The iPhone could not complete the location operation." : message)
    }
}

private let locationStartedCallback: RCLocationStartedCallback = { context in
    guard let context else { return }
    let contextBits = UInt(bitPattern: context)

    DispatchQueue.main.async {
        guard let context = UnsafeMutableRawPointer(bitPattern: contextBits) else { return }
        let coordinator = Unmanaged<LocalDeviceSessionCoordinator>
            .fromOpaque(context)
            .takeUnretainedValue()
        coordinator.nativeLocationStarted()
    }
}
