# Wayfarer

An iPhone location simulation app with its own branding, on-device pairing, fixed locations, walking/driving/cycling routes, joystick control, GPX, backups and ten languages. It uses LocalDevVPN to reach the iPhone's developer location service.

**[Install on your iPhone](https://lovie97.github.io/wayfarer/)** · **[Download the preview](https://github.com/lovie97/wayfarer/releases/tag/v0.1.5-build7)** · [Source and build guide](Wayfarer/README.md)

The default iPhone setup is **a-Shell mini → siboot → SideStore 0.7.0-alpha → Wayfarer**. The guide shows the required steps in order, with one copyable setup command and optional troubleshooting. It installs SideStore directly and includes a one-time Shortcuts setup for automatic refresh. Wayfarer's own pairing and everyday location operation happen on the iPhone.

With SideStore signed in and able to refresh itself, the install page opens the IPA directly in SideStore. Its optional [Wayfarer source](https://lovie97.github.io/wayfarer/source.json) provides future updates inside SideStore. A user confirmed SideStore 0.7.0-alpha and Wayfarer installation on iOS 27 using **Stable → Advanced → 0.7.0-alpha**. A later build-4 iPhone session confirmed walking start, expanded ETA and Stop & Restore; new build-5 behavior still needs device acceptance. Installing through SideStore does not automatically pair Wayfarer; the guide explains its separate confirmation in Settings.

## Development preview

Build 7 adds automatic foreground update checks and **Update with SideStore**. It recognizes published preview tags and same-version build increments, validates the release/package repository, and hands installation to SideStore for signing/confirmation. Update installation is disabled during active or interrupted sessions; prompts wait until idle on the main screen. Users on older builds need one current install to get the updater. Checks are daily while the app is active, not background push delivery.

Build 6 added **Unlock to Refresh Apps**, a discoverable Wayfarer Shortcuts action that requires authentication on the running iPhone before a refresh workflow continues. Add it before Connect VPN and SideStore Refresh All Apps; the shared download remains unchanged and needs this one-time insertion. The user subsequently tested a scheduled locked run: no authentication prompt appeared. That behavior remains unresolved; refresh unlocked for now.

Build 5 added a full-screen route editor with numbered editable waypoints, Undo/Redo, explicit Draw/Move map tools and optional road following. Map touches release camera following, zoom buttons preserve user control, and idle marker animation stops. A compact joystick leaves the map visible. The system activity ring uses confirmed route distance; session callbacks run independently of SwiftUI. Connect VPN opens LocalDevVPN with a return callback. Travel-mode spacing and empty-state cleanup are corrected. Build 6 passed 52 iOS unit/UI tests; build 7 passed 50 unit and 2 focused updater UI checks, with a waypoint-drag regression deferred; native-engine/backend results are retained from their unchanged prior runs. Build-4 route start, expanded ETA and stop/restoration were inspected on the iPhone. Build-5 on-device acceptance remains pending. See the [validation record](Wayfarer/VALIDATION.md) and [103-requirement implementation ledger](Wayfarer/IMPLEMENTATION.md). The initial phone-only bootstrap has its own [verification limits](docs/TESTING.md), including fresh devices without Developer Mode.

The release IPA is unsigned; SideStore signs it with the user's Apple Account. No signing certificate, provisioning profile, pairing record or Apple Account credential is supplied by this repository.

## Repository

- `Wayfarer/`: SwiftUI/MapKit app, pinned Rust transport, rebuilt XCFramework, tests and optional first-party backend.
- `docs/`: GitHub Pages installation guide, source feed and download metadata.
- `research/`: source history, protocol research and the documented feature inventory.

The app and installation guide include MIT-licensed components. Original copyright notices and dependency licenses are retained; see the [application license](Wayfarer/LICENSE) and [site notices](docs/NOTICES.md).

Location features require no Wayfarer backend. Public release checks and feedback links point to this repository. Optional analytics/support ingestion remains unconfigured. The guide has no analytics or credential-entry forms.
