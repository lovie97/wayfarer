# Wayfarer

An iPhone location simulation app with its own branding, on-device pairing, fixed locations, walking/driving/cycling routes, joystick control, GPX, backups and ten languages. It uses LocalDevVPN to reach the iPhone's developer location service.

**[Install on your iPhone](https://lovie97.github.io/wayfarer/)** · **[Download the preview](https://github.com/lovie97/wayfarer/releases/tag/v0.1.2-build4)** · [Source and build guide](Wayfarer/README.md)

The default iPhone setup is **a-Shell mini → siboot → SideStore 0.7.0-alpha → Wayfarer**. The guide shows the required steps in order, with one copyable setup command and optional troubleshooting. It installs SideStore directly and includes a one-time Shortcuts setup for automatic refresh. Wayfarer's own pairing and everyday location operation happen on the iPhone.

With SideStore signed in and able to refresh itself, the install page opens the IPA directly in SideStore. Its optional [Wayfarer source](https://lovie97.github.io/wayfarer/source.json) provides future updates inside SideStore. A user confirmed SideStore 0.7.0-alpha and Wayfarer installation on iOS 27 using **Stable → Advanced → 0.7.0-alpha**. Wayfarer pairing and location operation still need device validation. Installing through SideStore does not automatically pair Wayfarer; the guide explains its separate confirmation in Settings.

## Development preview

Build 4 separates Set Location from Plan Route, adds collapsible panels, persistent session status/restore controls, saved routes with backup support, live speed controls bounded by travel mode, subtle haptics, and ETA/status text in the system activity. Auto/Light/Dark appearance is retained. It passes 40 iOS unit/UI tests. The unchanged native engine previously passed nine tests and the backend six. Build-4 installation and live location/notification behavior still require physical iOS 27 validation. See the [validation record](Wayfarer/VALIDATION.md) and [103-requirement implementation ledger](Wayfarer/IMPLEMENTATION.md). The initial phone-only bootstrap has its own [verification limits](docs/TESTING.md), including fresh devices without Developer Mode.

The release IPA is unsigned; SideStore signs it with the user's Apple Account. No signing certificate, provisioning profile, pairing record or Apple Account credential is supplied by this repository.

## Repository

- `Wayfarer/`: SwiftUI/MapKit app, pinned Rust transport, rebuilt XCFramework, tests and optional first-party backend.
- `docs/`: GitHub Pages installation guide, source feed and download metadata.
- `research/`: source history, protocol research and the documented feature inventory.

The app and installation guide include MIT-licensed components. Original copyright notices and dependency licenses are retained; see the [application license](Wayfarer/LICENSE) and [site notices](docs/NOTICES.md).

Location features require no Wayfarer backend. Public release checks and feedback links point to this repository. Optional analytics/support ingestion remains unconfigured. The guide has no analytics or credential-entry forms.
