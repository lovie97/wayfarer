import SwiftUI

struct SavedRoutesView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss
    @State private var renaming: SavedRoute?
    @State private var name = ""
    @State private var error: String?
    let onSelect: (SavedRoute) -> Void

    var body: some View {
        List {
            if appModel.savedRoutes.isEmpty {
                ContentUnavailableView("No saved routes", systemImage: "point.topleft.down.to.point.bottomright.curvepath",
                    description: Text("Save a route from its preview to use it again."))
            }
            ForEach(appModel.savedRoutes) { route in
                Button {
                    onSelect(route)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: route.mode.symbol).foregroundStyle(WayfarerStyle.accent).frame(width: 28)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(route.name).font(.headline).foregroundStyle(.primary)
                            Text("\(L10n.t(route.mode.title)) · \(appModel.routeUnits.distanceString(MotionPath(points: route.coordinates).length)) · \(appModel.routeUnits.speedString(route.speedMetresPerSecond))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }.padding(.vertical, 4)
                }
                .swipeActions {
                    Button(role: .destructive) { appModel.removeRoute(route) } label: { Label("Delete", systemImage: "trash") }
                    Button { name = route.name; renaming = route } label: { Label("Rename", systemImage: "pencil") }
                }
                .contextMenu {
                    Button("Rename", systemImage: "pencil") { name = route.name; renaming = route }
                    Button("Delete", systemImage: "trash", role: .destructive) { appModel.removeRoute(route) }
                }
            }
        }
        .localizedNavigationTitle("Saved Routes")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Rename Route", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Route name", text: $name)
            Button("Cancel", role: .cancel) { renaming = nil }
            Button("Save") {
                if let renaming { do { try appModel.renameRoute(renaming, name: name) } catch { self.error = error.localizedDescription } }
                renaming = nil
            }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || name.count > 120)
        }
        .alert("Route Library", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) { error = nil }
        } message: { Text(L10n.t(error ?? "")) }
    }
}
