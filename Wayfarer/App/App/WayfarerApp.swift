import SwiftUI

@main
struct WayfarerApp: App {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var appModel: AppModel
    @AppStorage(L10n.preferenceKey) private var languageCode = AppLanguage.system.rawValue

    init() {
#if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--ui-testing"),
           let preferences = UserDefaults(suiteName: "app.wayfarer.uitests") {
            preferences.removePersistentDomain(forName: "app.wayfarer.uitests")
            UserDefaults.standard.set("en", forKey: L10n.preferenceKey)
            _appModel = State(initialValue: AppModel(preferences: preferences))
        } else {
            _appModel = State(initialValue: AppModel())
        }
#else
        _appModel = State(initialValue: AppModel())
#endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if appModel.hasCompletedOnboarding || shouldBypassOnboarding {
                    HomeView(
                        showDeviceSetupInitially: appModel.shouldPresentDeviceSetup
                            || shouldShowDeviceSetupInitially,
                        showSettingsInitially: shouldShowSettingsInitially
                    )
                    .transition(.opacity)
                } else {
                    OnboardingView()
                        .transition(.opacity)
                }
            }
                .environment(appModel)
                .environment(\.locale, language.locale)
                .environment(\.layoutDirection, language.isRightToLeft ? .rightToLeft : .leftToRight)
                .tint(Color(red: 0.02, green: 0.48, blue: 0.46))
                .preferredColorScheme(preferredColorScheme)
                .animation(
                    reduceMotion ? nil : .easeInOut(duration: 0.25),
                    value: appModel.hasCompletedOnboarding
                )
                .onOpenURL { url in
                    appModel.handleOpenURL(url)
                }
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    appModel.appBecameActive()
                }
        }
    }

    private var preferredColorScheme: ColorScheme? {
        switch appModel.appearance {
        case .automatic: nil
        case .light: .light
        case .dark: .dark
        }
    }

    private var language: AppLanguage { AppLanguage(rawValue: languageCode) ?? .system }

    private var shouldBypassOnboarding: Bool {
#if DEBUG
        ProcessInfo.processInfo.arguments.contains("--skip-onboarding")
            || shouldShowDeviceSetupInitially
            || shouldShowSettingsInitially
#else
        false
#endif
    }

    private var shouldShowDeviceSetupInitially: Bool {
#if DEBUG
        ProcessInfo.processInfo.arguments.contains("--show-device-setup")
#else
        false
#endif
    }

    private var shouldShowSettingsInitially: Bool {
#if DEBUG
        ProcessInfo.processInfo.arguments.contains("--show-settings")
#else
        false
#endif
    }
}
