import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system = "system"
    case english = "en"
    case hebrew = "he"
    case arabic = "ar"
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"
    case japanese = "ja"
    case vietnamese = "vi"
    case french = "fr"
    case german = "de"
    case spanish = "es"

    var id: String { rawValue }

    var englishName: String {
        switch self {
        case .system: "System Default"
        case .english: "English"
        case .hebrew: "Hebrew"
        case .arabic: "Arabic"
        case .simplifiedChinese: "Simplified Chinese"
        case .traditionalChinese: "Traditional Chinese"
        case .japanese: "Japanese"
        case .vietnamese: "Vietnamese"
        case .french: "French"
        case .german: "German"
        case .spanish: "Spanish"
        }
    }

    var nativeName: String {
        switch self {
        case .system: L10n.t("Follow the language of this iPhone")
        case .english: "English"
        case .hebrew: "עברית"
        case .arabic: "العربية"
        case .simplifiedChinese: "简体中文"
        case .traditionalChinese: "繁體中文"
        case .japanese: "日本語"
        case .vietnamese: "Tiếng Việt"
        case .french: "Français"
        case .german: "Deutsch"
        case .spanish: "Español"
        }
    }

    var locale: Locale { self == .system ? .current : Locale(identifier: rawValue) }
    var isRightToLeft: Bool {
        let language = self == .system ? Locale.current.language.languageCode?.identifier : rawValue
        return language == "ar" || language == "he"
    }
}

enum L10n {
    static let preferenceKey = "wayfarer.language"
    static var language: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: preferenceKey) ?? "system") ?? .system
    }

    static func t(_ key: String) -> String {
        let selected = language
        guard selected != .system,
              let path = Bundle.main.path(forResource: selected.rawValue, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return NSLocalizedString(key, comment: "")
        }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func pointCount(_ count: Int, language selected: AppLanguage? = nil) -> String {
        let selected = selected ?? language
        let bundle: Bundle
        if selected != .system,
           let path = Bundle.main.path(forResource: selected.rawValue, ofType: "lproj"),
           let localizedBundle = Bundle(path: path) {
            bundle = localizedBundle
        } else {
            bundle = .main
        }
        let format = bundle.localizedString(forKey: "route_point_count", value: "%lld points", table: nil)
        // Passing the chosen locale applies its plural rules and number formatting,
        // even when the app language differs from the iPhone's system language.
        return String(format: format, locale: selected.locale, arguments: [Int64(count)])
    }

    /// Keep coordinates, PINs and diagnostic identifiers readable in RTL layouts.
    static func technical(_ text: String) -> String { "\u{2066}\(text)\u{2069}" }
}

/// Presented UIKit hosts can retain the environment from the time they opened.
/// Observe the choice inside each presentation so switching also updates open sheets.
private struct LiveAppLanguage: ViewModifier {
    @AppStorage(L10n.preferenceKey) private var languageCode = AppLanguage.system.rawValue
    private var language: AppLanguage { AppLanguage(rawValue: languageCode) ?? .system }

    func body(content: Content) -> some View {
        content
            .environment(\.locale, language.locale)
            .environment(\.layoutDirection, language.isRightToLeft ? .rightToLeft : .leftToRight)
    }
}

private struct LocalizedNavigationTitle: ViewModifier {
    let key: String
    @AppStorage(L10n.preferenceKey) private var languageCode = AppLanguage.system.rawValue

    func body(content: Content) -> some View {
        // Read the stored choice here so UIKit receives a new title for every change.
        let _ = languageCode
        content.navigationTitle(Text(L10n.t(key)))
    }
}

extension View {
    func liveAppLanguage() -> some View { modifier(LiveAppLanguage()) }
    func localizedNavigationTitle(_ key: String) -> some View {
        modifier(LocalizedNavigationTitle(key: key))
    }
}
