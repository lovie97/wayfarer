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
            } footer: { Text("Checks stable releases by version. Drafts and prereleases are ignored. Automatic checks run at most once a day when a release feed is configured.") }
            if let release = appModel.updateService.latest {
                Section("New Version") {
                    Text(release.tag_name).font(.headline)
                    if let notes = release.body { Text(notes).font(.subheadline) }
                    Link("View Release", destination: release.html_url)
                    Button("Not Now") { appModel.updateService.dismiss() }
                }
            }
        }.localizedNavigationTitle("Updates").navigationBarTitleDisplayMode(.inline)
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
                    Text(release.tag_name).font(.headline)
                    if let notes = release.body { Text(notes) }
                    Link("View Release", destination: release.html_url).buttonStyle(.borderedProminent)
                    Button("Not Now") { onDismiss(); dismiss() }.buttonStyle(.bordered)
                }.padding(24)
            }.localizedNavigationTitle("Wayfarer Update").navigationBarTitleDisplayMode(.inline)
        }
    }
}
