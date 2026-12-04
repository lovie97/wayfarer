import SwiftUI

struct LicensesView: View {
    @State private var licenseText = ""
    var body: some View {
        ScrollView {
            Text(verbatim: licenseText)
                .font(.system(.footnote, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .localizedNavigationTitle("Open Source Licenses")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let original = Bundle.main.url(forResource: "LICENSE", withExtension: nil).flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
            let dependencies = Bundle.main.url(forResource: "DEPENDENCY_LICENSES", withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
            licenseText = original + "\n\n" + dependencies
        }
    }
}
