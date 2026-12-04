import SwiftUI

struct LanguageSettingsView: View {
    @AppStorage(L10n.preferenceKey) private var selectedLanguage = AppLanguage.system.rawValue

    var body: some View {
        List {
            Section {
                ForEach(AppLanguage.allCases) { language in
                    Button {
                        selectedLanguage = language.rawValue
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(language.englishName)
                                    .foregroundStyle(.primary)
                                Text(language.nativeName)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if selectedLanguage == language.rawValue {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.tint)
                                    .accessibilityLabel("Selected")
                            }
                        }
                        .padding(.vertical, 3)
                    }
                    .accessibilityAddTraits(selectedLanguage == language.rawValue ? .isSelected : [])
                }
            } footer: {
                Text("Language changes apply immediately. Your active location session continues.")
            }
        }
        .localizedNavigationTitle("Language")
        .navigationBarTitleDisplayMode(.inline)
    }
}
