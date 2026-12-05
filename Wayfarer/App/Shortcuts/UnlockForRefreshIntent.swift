import AppIntents

/// A system-enforced unlock checkpoint for a larger refresh workflow.
/// SideStore and VPN actions remain separate steps owned by the user's shortcut.
struct UnlockForRefreshIntent: AppIntent {
    static var title: LocalizedStringResource = "Unlock to Refresh Apps"
    static var description = IntentDescription("Require this iPhone to be unlocked before continuing a refresh shortcut. Add this action before Connect VPN and SideStore Refresh All Apps. This action does not refresh apps itself.")
    static var isDiscoverable: Bool { true }
    static var supportedModes: IntentModes { .background }
    static var authenticationPolicy: IntentAuthenticationPolicy { .requiresLocalDeviceAuthentication }

    func perform() async throws -> some IntentResult {
        // The system enforces authentication before invoking perform().
        // No app state, VPN, pairing, credentials or location session is touched here.
        try Task.checkCancellation()
        return .result()
    }
}
