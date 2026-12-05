import SwiftUI

struct UpdatesView: View {
    @Environment(AppModel.self) private var appModel
    var body: some View {
        List {
            Section {
                Button {
                    Task { await appModel.updateService.check(manual: true) }
                } label: {
                    HStack {
                        Label("Check for Updates", systemImage: "arrow.clockwise")
                        Spacer()
                        if appModel.updateService.isChecking { ProgressView() }
                    }
                }.disabled(appModel.updateService.isChecking)
                if let message = appModel.updateService.message { Text(LocalizedStringKey(message)).foregroundStyle(.secondary) }
            } footer: {
                Text("Checks published releases on this build’s update channel. Automatic checks run at most once a day when Wayfarer becomes active.")
                if appModel.updateService.includesPreviews { Text("Includes preview releases.") }
            }
            if let release = appModel.updateService.latest {
                Section("New Version") {
                    Text(release.displayName).font(.headline)
                    UpdateInstallActions(release: release)
                    if let notes = release.body { Text(notes).font(.subheadline) }
                    Link("View Release", destination: release.html_url)
                    Button("Not Now") { appModel.updateService.dismiss() }
                }
            }
        }.localizedNavigationTitle("Updates").navigationBarTitleDisplayMode(.inline)
    }
}

struct UpdateInstallActions: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openURL) private var openURL
    @State private var handoffFailed = false
    let release: ProductRelease
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let installURL = release.sideStoreInstallURL {
                Button {
                    guard !appModel.hasActiveOrPendingSession else { return }
                    openURL(installURL) { accepted in handoffFailed = !accepted }
                } label: { Label("Update with SideStore", systemImage: "arrow.down.app") }
                    .buttonStyle(.borderedProminent).disabled(appModel.hasActiveOrPendingSession)
                    .accessibilityIdentifier("update.install")
                if appModel.hasActiveOrPendingSession {
                    Text("Stop & Restore before installing an update.").font(.footnote).foregroundStyle(.secondary)
                }
                Text("Keep Wi-Fi and LocalDevVPN connected. SideStore signs the update and asks you to confirm installation.")
                    .font(.footnote).foregroundStyle(.secondary)
                if handoffFailed {
                    Text("SideStore could not be opened. Use the update guide instead.").font(.footnote).foregroundStyle(.secondary)
                }
            } else {
                Text("An install package is not available for this release.").font(.footnote).foregroundStyle(.secondary)
            }
            Link("Open Update Guide", destination: UpdateService.guideURL)
        }
    }
}

struct ReleaseAvailableView: View {
    let release: ProductRelease
    let onDismiss: () -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Label("A new version is available", systemImage: "arrow.down.app.fill").font(.title2.bold())
                    Text(release.displayName).font(.headline)
                    UpdateInstallActions(release: release)
                    if let notes = release.body { Text(notes) }
                    Link("View Release", destination: release.html_url)
                    Button("Not Now") { onDismiss(); dismiss() }.buttonStyle(.bordered)
                }.padding(24)
            }.localizedNavigationTitle("Wayfarer Update").navigationBarTitleDisplayMode(.inline)
        }
    }
}
