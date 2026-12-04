import SwiftUI

struct AboutRoamControlView: View {
    var body: some View {
        List {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "location.north.circle.fill").font(.system(size: 56)).foregroundStyle(.tint).accessibilityHidden(true)
                    Text("Wayfarer").font(.title.bold())
                    Text("Test this iPhone’s location and movement.").multilineTextAlignment(.center).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).padding(.vertical)
            }
            Section("Getting Started") {
                help("Pair This iPhone", "Enable Developer Mode. Prepare Settings, complete six-digit pairing, and keep the pairing record on this iPhone.", "iphone.and.arrow.forward")
                help("Connect LocalDevVPN", "Enable the local tunnel before starting. On cellular, follow the prompts to turn mobile data off and back on.", "network")
                help("Choose a Location", "Search places or coordinates, tap the map, or choose a favourite or recent place.", "mappin.and.ellipse")
            }
            Section("Location & Movement") {
                help("Fixed Location", "Start holds one location. Choose another place and tap Update Location to move the active session.", "location.fill")
                help("Walking, Driving & Cycling", "Preview Apple Maps directions, choose a mode and speed, then start. Pause holds position. Resume, reverse or choose a new destination to continue.", "figure.walk")
                help("Manual & GPX Routes", "Draw points or freehand strokes when directions are unavailable. Undo removes the last addition. Import a continuous GPX track or route, or export a prepared route.", "point.topleft.down.to.point.bottomright.curvepath")
                help("Joystick", "Drag for direction and speed; release to hold position. Movement points are not added to history.", "gamecontroller")
                help("Map Following", "Drag to explore the map. Tap the location control to follow movement again; tap the compass to face north.", "location.north.line")
            }
            Section("Stop & Recovery") {
                help("Stop & Restore", "Confirm Stop & Restore and keep Wayfarer open until the result is known. Other apps may need a fresh location sample to show the real position.", "stop.circle")
                help("Interrupted Sessions", "After an interruption, resume, restore the real location, or confirm it is already back. Launching Wayfarer never resumes a session automatically.", "arrow.clockwise")
                Text("iOS controls background execution. If movement stops, reopen Wayfarer to recover the session.").foregroundStyle(.secondary)
            }
            Section("Saved Data & Support") {
                help("Saved Places", "Rename, reorder or remove favourites. History holds 30 recent places. Backups include places and settings, but not pairing or sessions.", "heart")
                help("Connection Health", "Check the connection without changing location. Inspect accepted updates and restoration status. Review diagnostics before sharing.", "stethoscope")
                help("Privacy", "Optional usage statistics start off and exclude locations, routes and pairing keys. Privacy Details explains install-country counts and support uploads.", "hand.raised")
            }
            Section("Open Source Notices") {
                Text("Wayfarer uses MIT-licensed code from Roam Control 0.9.0 and idevice. Copyright and license notices are included in the project and app resources.").font(.caption)
            }
        }.localizedNavigationTitle("About Wayfarer").navigationBarTitleDisplayMode(.inline)
    }
    private func help(_ title: LocalizedStringKey, _ text: LocalizedStringKey, _ symbol: String) -> some View {
        Label { VStack(alignment: .leading, spacing: 5) { Text(title).font(.headline); Text(text).font(.subheadline).foregroundStyle(.secondary) } } icon: { Image(systemName: symbol).foregroundStyle(.tint) }.padding(.vertical, 3)
    }
}
