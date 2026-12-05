import SwiftUI

struct ConnectionHealthView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var diagnostics = ConnectionDiagnosticsCoordinator()
    @State private var isShowingDeviceSetup = false
    @State private var showingReview = false

    var body: some View {
        List {
            Section("Connection Health") {
                healthRow(
                    title: "Pairing",
                    value: pairingValue,
                    symbol: pairingSymbol,
                    color: pairingColor
                )

                if let message = appModel.pairingConnectionFailure {
                    Text(L10n.t(message))
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                healthRow(
                    title: "LocalDevVPN",
                    value: localDevVPNValue,
                    symbol: localDevVPNSymbol,
                    color: localDevVPNColor
                )

                healthRow(
                    title: "Location Session",
                    value: sessionValue,
                    symbol: sessionSymbol,
                    color: sessionColor
                )
            }

            Section("Restoration & Writes") {
                LabeledContent("Restoration") { Text(LocalizedStringKey(appModel.deviceSession.restorationStatus)) }
                LabeledContent("Accepted writes", value: String(appModel.deviceSession.acceptedUpdateCount))
                if let lastWrite = appModel.deviceSession.lastWriteAt { LabeledContent("Last accepted write", value: lastWrite.formatted(date: .omitted, time: .standard)) }
                Text("After a confirmed clear, other apps may briefly show a cached position while iOS obtains a fresh real location.").font(.caption).foregroundStyle(.secondary)
            }

            Section("Current Location") {
                LabeledContent("Place", value: activeTarget?.name ?? "None")
                LabeledContent("Coordinates", value: coordinatesValue)

                if let activeTarget, !activeTarget.subtitle.isEmpty {
                    LabeledContent("Area", value: activeTarget.subtitle)
                }
            }

            Section {
                Button {
                    Task { await runConnectionCheck() }
                } label: {
                    HStack {
                        Label("Run Connection Check", systemImage: "stethoscope")
                        Spacer()
                        if diagnostics.state == .running {
                            ProgressView()
                        }
                    }
                }
                .disabled(diagnostics.state == .running)

                if let resultMessage {
                    Label(LocalizedStringKey(resultMessage), systemImage: resultSymbol)
                        .font(.subheadline)
                        .foregroundStyle(resultColor)
                }

                if let lastChecked = diagnostics.lastChecked {
                    LabeledContent(
                        "Last checked",
                        value: lastChecked.formatted(date: .omitted, time: .shortened)
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            } header: {
                Text("Connection Check")
            } footer: {
                Text("This checks the saved pairing record and whether the paired iPhone is visible through LocalDevVPN. It never starts, changes, or stops your location.")
            }

            Section {
                Button { UIPasteboard.general.string = diagnosticsText } label: { Label("Copy Diagnostics", systemImage: "doc.on.doc") }
                Button { showingReview = true } label: { Label("Review & Submit Diagnostics", systemImage: "doc.text.magnifyingglass") }
                ShareLink(
                    item: diagnosticsText,
                    subject: Text("Wayfarer Diagnostics")
                ) {
                    Label("Share Diagnostics", systemImage: "square.and.arrow.up")
                }
            } footer: {
                Text("Choose where to send or save the report using the iOS share sheet. It never includes pairing keys or PINs.")
            }

            Section("Other VPNs") {
                Text("LocalDevVPN uses the Device VPN connection. A second app using Device VPN can interrupt it. A separate Personal VPN, such as an IKEv2 profile, may coexist; compatibility depends on configuration.")
                Text("If connection fails, pause the other VPN, keep LocalDevVPN enabled, and run the check again.").foregroundStyle(.secondary)
            }

            Section("Help") {
                Button {
                    isShowingDeviceSetup = true
                } label: {
                    Label("Pairing & Connection", systemImage: "iphone.and.arrow.forward")
                }
                .foregroundStyle(.primary)

                Link(destination: appModel.localDevVPNInstallURL) {
                    Label("Open LocalDevVPN in App Store", systemImage: "arrow.up.right.square")
                }
            }
        }
        .localizedNavigationTitle("Connection Health")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            diagnostics.cancel()
        }
        .sheet(isPresented: $showingReview) { DiagnosticsReviewView(snapshot: supportSnapshot) }
        .sheet(isPresented: $isShowingDeviceSetup) {
            PairingSetupView()
                .environment(appModel)
        }
    }

    private var activeTarget: LocationTarget? {
        if case .active(let target) = appModel.deviceSession.phase {
            return target
        }
        return nil
    }

    private var coordinatesValue: String {
        guard let activeTarget else { return L10n.t("None") }
        return L10n.technical(String(format: "%.5f, %.5f", activeTarget.latitude, activeTarget.longitude))
    }

    private var pairingValue: String {
        if appModel.pairingConnectionFailure != nil { return "Connection error" }
        switch appModel.pairingStatus {
        case .checking: return "Checking"
        case .importing: return "Importing"
        case .notPaired: return "Not paired"
        case .paired:
            if case .active = appModel.connectionState { return "Connected" }
            return "Pairing saved"
        case .failed: return "Problem"
        }
    }

    private var pairingSymbol: String {
        if appModel.pairingConnectionFailure != nil { return "exclamationmark.triangle.fill" }
        switch appModel.pairingStatus {
        case .checking, .importing: return "arrow.triangle.2.circlepath"
        case .notPaired: return "exclamationmark.circle"
        case .paired:
            if case .active = appModel.connectionState { return "checkmark.circle.fill" }
            return "doc.badge.clock"
        case .failed: return "xmark.circle.fill"
        }
    }

    private var pairingColor: Color {
        if appModel.pairingConnectionFailure != nil { return .red }
        switch appModel.pairingStatus {
        case .checking, .importing: return .blue
        case .notPaired: return .orange
        case .paired:
            if case .active = appModel.connectionState { return .green }
            return .blue
        case .failed: return .red
        }
    }

    private var localDevVPNValue: String {
        switch diagnostics.state {
        case .notRun:
            if case .active = appModel.deviceSession.phase { return "Connected" }
            return "Not checked"
        case .running: return "Checking"
        case .passed: return "Reachable"
        case .failed: return "Not reachable"
        }
    }

    private var localDevVPNSymbol: String {
        switch diagnostics.state {
        case .notRun:
            if case .active = appModel.deviceSession.phase { return "checkmark.circle.fill" }
            return "questionmark.circle"
        case .running: return "arrow.triangle.2.circlepath"
        case .passed: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        }
    }

    private var localDevVPNColor: Color {
        switch diagnostics.state {
        case .notRun:
            if case .active = appModel.deviceSession.phase { return .green }
            return .secondary
        case .running: return .blue
        case .passed: return .green
        case .failed: return .red
        }
    }

    private var sessionValue: String {
        switch appModel.deviceSession.phase {
        case .idle: "Inactive"
        case .openingLocalDevVPN: "Opening LocalDevVPN"
        case .discovering: "Finding this iPhone"
        case .connecting: "Connecting"
        case .active: "Active"
        case .stopping: "Stopping"
        case .failed: "Failed"
        }
    }

    private var sessionSymbol: String {
        switch appModel.deviceSession.phase {
        case .idle: "pause.circle"
        case .openingLocalDevVPN, .discovering, .connecting: "arrow.triangle.2.circlepath"
        case .active: "location.circle.fill"
        case .stopping: "stop.circle"
        case .failed: "exclamationmark.triangle.fill"
        }
    }

    private var sessionColor: Color {
        switch appModel.deviceSession.phase {
        case .idle: .secondary
        case .openingLocalDevVPN, .discovering, .connecting, .stopping: .blue
        case .active: .green
        case .failed: .red
        }
    }

    private var resultMessage: String? {
        switch diagnostics.state {
        case .notRun, .running: nil
        case .passed(let message), .failed(let message): message
        }
    }

    private var resultSymbol: String {
        switch diagnostics.state {
        case .passed: "checkmark.circle.fill"
        case .failed: "exclamationmark.triangle.fill"
        case .notRun, .running: "circle"
        }
    }

    private var resultColor: Color {
        switch diagnostics.state {
        case .passed: .green
        case .failed: .red
        case .notRun, .running: .secondary
        }
    }

    private func healthRow(
        title: String,
        value: String,
        symbol: String,
        color: Color
    ) -> some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: symbol)
                        .foregroundStyle(color)
                        .frame(width: 22)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(LocalizedStringKey(title))
                        Text(LocalizedStringKey(value))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                HStack(spacing: 12) {
                    Image(systemName: symbol)
                        .foregroundStyle(color)
                        .frame(width: 22)
                    Text(LocalizedStringKey(title))
                    Spacer()
                    Text(LocalizedStringKey(value))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(L10n.t(title)), \(L10n.t(value))")
    }

    @MainActor
    private func runConnectionCheck() async {
        do {
            let pairingRecord = try await appModel.pairingService.pairingRecordData()
            diagnostics.run(
                pairingRecord: pairingRecord,
                sessionPhase: appModel.deviceSession.phase,
                lastWriteAt: appModel.deviceSession.lastWriteAt
            )
        } catch {
            diagnostics.run(pairingRecord: nil, sessionPhase: appModel.deviceSession.phase)
        }
    }

    private var supportSnapshot: SupportSnapshot {
        SupportSnapshot(
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unknown",
            build: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unknown",
            iosVersion: UIDevice.current.systemVersion,
            buildTimestamp: Bundle.main.object(forInfoDictionaryKey: "WayfarerBuildTimestamp") as? String ?? "Unknown",
            pairing: pairingValue,
            session: sessionValue,
            connectionCheck: diagnosticResultText,
            acceptedWrites: appModel.deviceSession.acceptedUpdateCount,
            restoration: appModel.deviceSession.lastStopWasConfirmed ? "Clear confirmed" : "Not confirmed"
        )
    }

    private var diagnosticsText: String { supportSnapshot.text }

    private var diagnosticResultText: String {
        switch diagnostics.state {
        case .notRun: "Not run"
        case .running: "Running"
        case .passed: "Passed"
        case .failed: "Failed"
        }
    }

}

#Preview {
    NavigationStack {
        ConnectionHealthView()
            .environment(AppModel())
    }
}
