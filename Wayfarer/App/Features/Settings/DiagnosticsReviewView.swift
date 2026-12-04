import SwiftUI

struct DiagnosticsReviewView: View {
    let snapshot: SupportSnapshot
    @Environment(\.dismiss) private var dismiss
    @State private var isSubmitting = false
    @State private var receipt: SupportReceipt?
    @State private var message: String?
    var body: some View {
        NavigationStack {
            List {
                Section("Report Preview") { Text(snapshot.text).font(.system(.caption, design: .monospaced)).textSelection(.enabled).environment(\.layoutDirection, .leftToRight) }
                Section {
                    Text("This report excludes coordinates, place names, search text, routes, pairing records, PINs and device identifiers. Upload occurs only when you tap Submit.")
                    if ServiceConfiguration.analyticsConfigured {
                        Text("The configured service retains reports for the period below. The supplied backend does not persist connection IP addresses.")
                        LabeledContent("Retention (days)", value: String(ServiceConfiguration.supportRetentionDays))
                    } else { Text("Support upload is not configured for this build. Copy or save the report instead.").foregroundStyle(.secondary) }
                }
                Section {
                    Button {
                        isSubmitting = true
                        Task {
                            defer { isSubmitting = false }
                            do { receipt = try await SupportService.submit(snapshot) }
                            catch { message = error.localizedDescription }
                        }
                    } label: {
                        HStack { Text("Submit Diagnostics"); Spacer(); if isSubmitting { ProgressView() } }
                    }.disabled(isSubmitting || receipt != nil || !ServiceConfiguration.analyticsConfigured)
                    ShareLink(item: snapshot.text) { Label("Save or Share Report", systemImage: "square.and.arrow.up") }
                    Button { UIPasteboard.general.string = snapshot.text } label: { Label("Copy Report", systemImage: "doc.on.doc") }
                }
                if let receipt {
                    Section("Support Code") {
                        Text(receipt.code).font(.title.monospaced()).textSelection(.enabled)
                        Text("Keep this code for your support request.")
                        LabeledContent("Retention (days)", value: String(receipt.retentionDays))
                    }
                }
                if let message { Section { Text(LocalizedStringKey(message)).foregroundStyle(.secondary) } }
            }
            .localizedNavigationTitle("Review Diagnostics").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
