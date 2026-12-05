import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct PairingSetupView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isImporting = false
    @State private var isConfirmingRemoval = false
    @State private var isPreparingPairing = false

    private let localDevVPNURL = URL(string: "https://apps.apple.com/app/localdevvpn/id6755608044")!

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    statusCard
                    requirementsCard
                    privacyCard
                }
                .padding(16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .localizedNavigationTitle("Device Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $isImporting) {
            PairingDocumentPicker(types: allowedPairingTypes) { url in
                isImporting = false
                guard let url else { return }
                Task { await appModel.importPairingRecord(from: url) }
            }
        }
        .sheet(isPresented: $isPreparingPairing) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Label("Get Settings ready", systemImage: "gearshape.2.fill")
                            .font(.title2.bold())
                        Text("Open Settings › Privacy & Security › Developer Mode and leave that screen ready. Then return here to begin pairing.")
                        Text("The pairing timer starts only when you tap Begin Pairing. Choose Pair with Wayfarer in Settings and enter the six-digit code shown by Wayfarer.")
                            .foregroundStyle(.secondary)
                        Button("Begin Pairing") {
                            isPreparingPairing = false
                            appModel.startOnDevicePairing()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }.padding(24)
                }
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { isPreparingPairing = false } } }
            }
            .liveAppLanguage()
            .presentationDetents([.medium, .large])
        }
        .confirmationDialog(
            "Remove this pairing record?",
            isPresented: $isConfirmingRemoval,
            titleVisibility: .visible
        ) {
            Button("Remove Pairing", role: .destructive) {
                Task { await appModel.removePairingRecord() }
            }
        } message: {
            Text("Wayfarer will need a new RPPairing file before it can connect again.")
        }
        .liveAppLanguage()
    }

    private var statusCard: some View {
        setupCard {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: statusSymbol)
                    .font(.title2)
                    .foregroundStyle(statusColor)
                    .frame(width: 32)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 5) {
                    Text(LocalizedStringKey(statusTitle))
                        .font(.headline)
                    Text(LocalizedStringKey(statusMessage))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(L10n.t(statusTitle)). \(L10n.t(statusMessage))"))

            if case .paired(let summary) = appModel.pairingStatus {
                Divider()

                pairingDetail(title: "Fingerprint", value: summary.fingerprint, monospaced: true)

                pairingDetail(
                    title: "Added",
                    value: summary.importedAt.formatted(date: .abbreviated, time: .shortened)
                )

                if appModel.onDevicePairing.isAvailableOnThisDevice {
                    pairingProgress
                    if appModel.onDevicePairing.isRunning {
                        Button("Cancel Pairing", role: .cancel) { appModel.cancelOnDevicePairing() }
                            .buttonStyle(.bordered)
                            .disabled(appModel.onDevicePairing.phase == .storing)
                            .frame(maxWidth: .infinity)
                    } else {
                        Button("Pair This iPhone Again") { isPreparingPairing = true }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .disabled(!appModel.canModifyPairing)
                            .frame(maxWidth: .infinity)
                        Text("Your existing pairing is replaced only after the new pairing succeeds. Interrupted sessions are kept.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Button("Replace Pairing File") {
                    isImporting = true
                }
                .disabled(!appModel.canModifyPairing)
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)

                Button("Remove Pairing", role: .destructive) {
                    isConfirmingRemoval = true
                }
                .disabled(!appModel.canModifyPairing || appModel.hasActiveOrPendingSession)
                .frame(maxWidth: .infinity)
            } else {
                pairingProgress

                if appModel.onDevicePairing.isAvailableOnThisDevice {
                    if appModel.onDevicePairing.isRunning {
                        Button("Cancel Pairing", role: .cancel) {
                            appModel.cancelOnDevicePairing()
                        }
                        .buttonStyle(.bordered)
                        .disabled(appModel.onDevicePairing.phase == .storing)
                        .frame(maxWidth: .infinity)
                    } else {
                        Button {
                            isPreparingPairing = true
                        } label: {
                            Label(LocalizedStringKey(pairingActionTitle), systemImage: "iphone.and.arrow.forward")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(!appModel.canModifyPairing)
                    }
                } else {
                    Label("On-device pairing requires a physical iPhone running iOS 27 or later.", systemImage: "iphone")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Button {
                    isImporting = true
                } label: {
                    Label("Import Existing File", systemImage: "doc.badge.plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!appModel.canModifyPairing)
            }
        }
    }

    @ViewBuilder
    private var pairingProgress: some View {
        switch appModel.onDevicePairing.phase {
        case .idle, .success, .failed:
            EmptyView()

        case .preparing:
            Divider()
            Label {
                Text("Preparing a secure pairing session…")
            } icon: {
                ProgressView()
            }
            .font(.subheadline)

        case .waitingForSettings:
            Divider()
            VStack(alignment: .leading, spacing: 10) {
                Text("Finish in Settings")
                    .font(.subheadline.weight(.semibold))
                instructionRow("Open Settings › Privacy & Security › Developer Mode.")
                instructionRow("Tap Pair with Wayfarer.")
                instructionRow("Use the code shown here when iOS asks for it.")
            }

        case .showingPIN(let pin):
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                Text("Enter this code in Settings")
                    .font(.subheadline.weight(.semibold))
                Text(L10n.technical(pin.map(String.init).joined(separator: " ")))
                    .font(.largeTitle.weight(.semibold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(.blue)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                    .accessibilityLabel("Pairing code \(pin)")
                Text("The code is generated on this iPhone and expires with this pairing attempt.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

        case .storing:
            Divider()
            Label {
                Text("Securing the pairing record in Keychain…")
            } icon: {
                ProgressView()
            }
            .font(.subheadline)

        case .cancelling:
            Divider()
            Label {
                Text("Stopping pairing…")
            } icon: {
                ProgressView()
            }
            .font(.subheadline)
        }
    }

    private var requirementsCard: some View {
        setupCard {
            Text("Before connecting")
                .font(.headline)

            requirementRow(number: "1", text: "Pair this iPhone here, or import its existing RPPairing file.")
            Text("First-time pairing needs your confirmation in iPhone Settings. Installing Wayfarer or SideStore does not complete that step.")
                .font(.caption)
                .foregroundStyle(.secondary)
            requirementRow(number: "2", text: "Install LocalDevVPN and switch it on.")
            requirementRow(number: "3", text: "Keep Developer Mode enabled on the iPhone.")

            Link(destination: localDevVPNURL) {
                Label("View LocalDevVPN", systemImage: "arrow.up.right.square")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Text("New on-device pairing is available on iOS 27. The simulator can test the screen, but Apple only exposes the real handshake on a physical iPhone.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var privacyCard: some View {
        setupCard {
            Label("Stored securely", systemImage: "lock.shield")
                .font(.headline)
                .foregroundStyle(.green)

            Text("The pairing record is generated or checked on this iPhone, then stored only in its Keychain. Wayfarer does not upload it.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func setupCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func requirementRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(.blue, in: Circle())

            Text(LocalizedStringKey(text))
                .font(.subheadline)
                .padding(.top, 2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: String(format: L10n.t("Step %@. %@"), number, L10n.t(text))))
    }

    private func instructionRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.blue)
                .padding(.top, 3)
            Text(LocalizedStringKey(text))
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(text)))
    }

    private func pairingDetail(
        title: String,
        value: String,
        monospaced: Bool = false
    ) -> some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    Text(LocalizedStringKey(title))
                        .foregroundStyle(.secondary)
                    Text(value)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(monospaced ? .caption.monospaced() : .caption)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                LabeledContent {
                    Text(value)
                } label: {
                    Text(LocalizedStringKey(title))
                }
                    .font(monospaced ? .caption.monospaced() : .caption)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(L10n.t(title)), \(value)"))
    }

    private var allowedPairingTypes: [UTType] {
        var types: [UTType] = [.propertyList]
        if let mobileDevicePairing = UTType(filenameExtension: "mobiledevicepairing") {
            types.append(mobileDevicePairing)
        }
        return types
    }

    private var pairingActionTitle: String {
        if case .failed = appModel.onDevicePairing.phase { return "Try Pairing Again" }
        return "Pair This iPhone"
    }

    private var statusSymbol: String {
        switch appModel.onDevicePairing.phase {
        case .preparing, .waitingForSettings, .showingPIN, .storing, .cancelling:
            return "iphone.radiowaves.left.and.right"
        case .failed:
            return "exclamationmark.triangle.fill"
        case .idle, .success:
            break
        }

        switch appModel.pairingStatus {
        case .checking, .importing: return "arrow.triangle.2.circlepath"
        case .notPaired: return "iphone.badge.exclamationmark"
        case .paired:
            if appModel.pairingConnectionFailure != nil { return "exclamationmark.triangle.fill" }
            if case .active = appModel.connectionState { return "checkmark.shield.fill" }
            return "doc.badge.clock"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }

    private var statusColor: Color {
        switch appModel.onDevicePairing.phase {
        case .preparing, .waitingForSettings, .showingPIN, .storing, .cancelling:
            return .blue
        case .failed:
            return .red
        case .idle, .success:
            break
        }

        switch appModel.pairingStatus {
        case .checking, .importing: return .blue
        case .notPaired: return .orange
        case .paired:
            if appModel.pairingConnectionFailure != nil { return .orange }
            if case .active = appModel.connectionState { return .green }
            return .blue
        case .failed: return .red
        }
    }

    private var statusTitle: String {
        switch appModel.onDevicePairing.phase {
        case .preparing: return "Preparing pairing"
        case .waitingForSettings: return "Ready in Settings"
        case .showingPIN: return "Pairing code ready"
        case .storing: return "Finishing pairing"
        case .cancelling: return "Stopping pairing"
        case .failed: return "Pairing problem"
        case .idle, .success: break
        }

        switch appModel.pairingStatus {
        case .checking: return "Checking this iPhone"
        case .importing: return "Checking pairing file"
        case .notPaired: return "Pairing required"
        case .paired:
            if appModel.pairingConnectionFailure != nil { return "Connection needs attention" }
            switch appModel.connectionState {
            case .active: return "Connected to this iPhone"
            case .connecting: return "Connecting to this iPhone"
            default: return "Pairing saved"
            }
        case .failed: return "Pairing problem"
        }
    }

    private var statusMessage: String {
        switch appModel.onDevicePairing.phase {
        case .preparing:
            return "Starting a private session on this iPhone."
        case .waitingForSettings:
            return "Wayfarer is visible to the iOS pairing screen."
        case .showingPIN:
            return "Enter the six-digit code in Settings to confirm."
        case .storing:
            return "The handshake worked. Saving its keys securely."
        case .cancelling:
            return "Closing the local session and advertisement."
        case .failed(let message):
            return message
        case .idle, .success:
            break
        }

        switch appModel.pairingStatus {
        case .checking:
            return "Looking for a securely stored pairing record."
        case .importing:
            return "Validating the record and its keys."
        case .notPaired:
            return appModel.onDevicePairing.isAvailableOnThisDevice
                ? "Create the pairing securely on this iPhone, or import an existing file."
                : "Connect your physical iPhone to create the pairing, or import an existing file."
        case .paired:
            if let message = appModel.pairingConnectionFailure { return message }
            switch appModel.connectionState {
            case .active: return "Wayfarer is connected to this iPhone."
            case .connecting: return "Checking the saved pairing with this iPhone."
            default: return "The pairing record is saved. Start a connection to check whether this iPhone still accepts it."
            }
        case .failed(let message):
            return message
        }
    }
}

#Preview {
    PairingSetupView()
        .environment(AppModel())
}

private struct PairingDocumentPicker: UIViewControllerRepresentable {
    let types: [UTType]
    let completion: (URL?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(completion: completion) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let completion: (URL?) -> Void
        init(completion: @escaping (URL?) -> Void) { self.completion = completion }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { completion(urls.first) }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { completion(nil) }
    }
}
