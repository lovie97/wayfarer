import SwiftUI

struct UsageStatisticsPrivacyView: View {
    var body: some View {
        List {
            Section {
                Label("Optional usage statistics are off by default.", systemImage: "hand.raised.fill")
                if !ServiceConfiguration.analyticsConfigured { Text("This build has no statistics or support service configured. No usage statistics or country-count requests are sent.").foregroundStyle(.secondary) }
            }
            Section("Shared When Enabled") {
                Label("Hashed random installation identifier", systemImage: "number.circle")
                Label("Event time, app version/build and iOS version", systemImage: "clock")
                Label("Fixed activity counts for onboarding, pairing and location sessions", systemImage: "chart.bar")
                Label("Fixed failure stage and recovery categories", systemImage: "stethoscope")
            }
            Section("Excluded From Statistics") {
                Text("Coordinates, places, searches, favourites, history, routes, GPX content, pairing records, PINs, device names, Apple ID and diagnostic report text are never attached to usage events.")
            }
            Section("Control & Retention") {
                Text("Turning sharing off stops new reports, cancels pending usage requests and deletes the local random identity. Enabling it again creates a new identity. It cannot withdraw anonymous events already received.")
                Text("The supplied first-party service removes usage events after 90 days. No third-party analytics SDK is included. Network requests necessarily reveal the connection IP to the receiving server; the supplied backend does not persist IP addresses.")
            }
            Section("Separate Install Country Count") {
                Text("When a first-party service is configured, one bodyless request after onboarding estimates aggregate installs by country. This is separate from the optional usage toggle. No installation identifier or location is sent. The server derives approximate country from the connection IP and stores only aggregate totals.")
                Text("A failed request retries on a later foreground activation. Success is remembered across app reset. Reinstalling can count again; a VPN may be counted in its exit country.")
            }
            Section("Manual Diagnostics") {
                Text("A support report is uploaded only after you review its exact contents and tap Submit. It has a separate support code and retention period shown before submission.")
            }
            Section("Maps") {
                Text("Map search and directions use Apple Maps services. Saved places and routes stay in local app storage, but searching or requesting directions requires network access to Apple.")
            }
        }.localizedNavigationTitle("Privacy Details").navigationBarTitleDisplayMode(.inline)
    }
}
