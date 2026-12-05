import SwiftUI

struct ConnectionBadge: View {
    let state: ConnectionState

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)

            Text(LocalizedStringKey(label))
                .font(.caption2.weight(.medium))

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Connection status: \(L10n.t(label))"))
    }

    private var label: String {
        switch state {
        case .notConfigured: "Set up iPhone"
        case .ready: "Ready to connect"
        case .connecting: "Connecting…"
        case .active: "Session active"
        case .failed: "Connection error"
        }
    }

    private var color: Color {
        switch state {
        case .notConfigured: .orange
        case .ready: WayfarerStyle.accent
        case .connecting: .blue
        case .active: WayfarerStyle.accent
        case .failed: .red
        }
    }
}
