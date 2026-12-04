import SwiftUI
import UniformTypeIdentifiers

struct CopyingDataDocumentPicker: UIViewControllerRepresentable {
    let types: [UTType]
    let onPick: (URL) -> Void
    let onCancel: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: CopyingDataDocumentPicker
        init(parent: CopyingDataDocumentPicker) { self.parent = parent }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first { parent.onPick(url) } else { parent.onCancel() }
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { parent.onCancel() }
    }
}

struct BackupRestoreView: View {
    @Environment(AppModel.self) private var appModel
    @State private var showingImport = false
    @State private var pendingBackup: Data?
    @State private var exportURL: URL?
    @State private var message: String?
    var body: some View {
        List {
            Section {
                Label("Favourites, history and selected settings", systemImage: "checkmark.circle.fill")
                Text("Includes appearance, map style, distance units, coordinate compatibility and movement speeds.").font(.caption).foregroundStyle(.secondary)
            } header: { Text("Included") }
            Section("Excluded") {
                Text("Pairing credentials, active or interrupted sessions, diagnostics, analytics consent and analytics identity are excluded. Pair this iPhone separately after moving an installation.")
            }
            Section {
                Button {
                    do {
                        let data = try appModel.backupData()
                        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Wayfarer-Backup-\(Int(Date().timeIntervalSince1970)).json")
                        try data.write(to: url, options: .atomic)
                        exportURL = url
                    } catch { message = error.localizedDescription }
                } label: { Label("Create Backup", systemImage: "square.and.arrow.up") }
                if let exportURL {
                    ShareLink(item: exportURL) { Label("Save or Share Backup", systemImage: "externaldrive") }
                }
                Button { showingImport = true } label: { Label("Restore Backup", systemImage: "square.and.arrow.down") }
                    .disabled(appModel.hasActiveOrPendingSession)
            } footer: {
                Text("Backups contain saved place names and coordinates. Save them somewhere private. Restoring replaces favourites, history and supported settings; stop the active session first.")
            }
            if let message { Section { Text(LocalizedStringKey(message)).foregroundStyle(.secondary) } }
        }
        .localizedNavigationTitle("Backup & Restore")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingImport) {
            CopyingDataDocumentPicker(types: [.json, .data], onPick: { url in
                showingImport = false
                let granted = url.startAccessingSecurityScopedResource()
                defer { if granted { url.stopAccessingSecurityScopedResource() } }
                do {
                    let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                    guard size <= 8_000_000 else { throw BackupError.tooLarge }
                    let data = try Data(contentsOf: url)
                    _ = try WayfarerBackup.decode(data)
                    pendingBackup = data
                } catch { message = error.localizedDescription }
            }, onCancel: { showingImport = false })
        }
        .confirmationDialog("Replace saved places and settings?", isPresented: Binding(get: { pendingBackup != nil }, set: { if !$0 { pendingBackup = nil } }), titleVisibility: .visible) {
            Button("Restore Backup", role: .destructive) {
                guard let data = pendingBackup else { return }
                do { try appModel.restoreBackup(data); message = "Backup restored. Pairing and privacy choices were kept." }
                catch { message = error.localizedDescription }
                pendingBackup = nil
            }
            Button("Cancel", role: .cancel) { pendingBackup = nil }
        } message: { Text("This backup has been validated. Your pairing credentials and privacy consent will not be replaced.") }
    }
}

struct MovementSettingsView: View {
    @Environment(AppModel.self) private var appModel
    var body: some View {
        Form {
            Section("Units") {
                Picker("Distance", selection: Binding(get: { appModel.routeUnits }, set: appModel.setRouteUnits)) {
                    ForEach(RouteUnits.allCases) { Text(LocalizedStringKey($0.title)).tag($0) }
                }
            }
            Section("Custom Speeds") {
                speedControl("Walking", value: Binding(get: { appModel.customWalkingSpeed }, set: appModel.setCustomWalkingSpeed), range: 0.2...4)
                speedControl("Cycling", value: Binding(get: { appModel.customCyclingSpeed }, set: appModel.setCustomCyclingSpeed), range: 0.5...25)
                speedControl("Driving", value: Binding(get: { appModel.customDrivingSpeed }, set: appModel.setCustomDrivingSpeed), range: 0.5...70)
            }
            Section {
                Text("Driving and cycling slow at bends and near the destination. Set speeds are targets; current speed can be lower.").foregroundStyle(.secondary)
            }
        }.localizedNavigationTitle("Movement & Units").navigationBarTitleDisplayMode(.inline)
    }
    private func speedControl(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            LabeledContent(title, value: appModel.routeUnits.speedString(value.wrappedValue))
            Slider(value: value, in: range).accessibilityLabel(title).accessibilityValue(appModel.routeUnits.speedString(value.wrappedValue))
        }.padding(.vertical, 4)
    }
}

struct CoordinateCompatibilityView: View {
    @Environment(AppModel.self) private var appModel
    var body: some View {
        Form {
            Picker("Mainland China Correction", selection: Binding(get: { appModel.locationCompatibility }, set: appModel.setLocationCompatibility)) {
                ForEach(LocationCompatibility.allCases) { Text(LocalizedStringKey($0.title)).tag($0) }
            }.pickerStyle(.inline)
            Section {
                Text("Use correction only if Apple Maps selections appear offset in mainland China. Automatic corrects map-sourced coordinates only when Apple identifies the country as mainland China. Unknown-country selections remain unchanged. Manually entered and imported coordinates are unchanged. Force also corrects manual and imported coordinates within that region.")
                Text("The map pin remains where you selected it. Correction is applied once, only to the coordinate sent to the device. Leave Off outside this use case.").foregroundStyle(.secondary)
            }
        }.localizedNavigationTitle("Location Compatibility").navigationBarTitleDisplayMode(.inline)
    }
}
