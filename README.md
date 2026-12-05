# Wayfarer

An iPhone location simulation app with its own branding, on-device pairing, fixed locations, walking/driving/cycling routes, joystick control, GPX, backups and ten languages. It uses LocalDevVPN to reach the iPhone's developer location service.

**[Install on your iPhone](https://lovie97.github.io/wayfarer/)** · **[Download the preview](https://github.com/lovie97/wayfarer/releases/tag/v0.1.0-build1)** · [Source and build guide](Wayfarer/README.md)

The install page follows the Toke-n guide's two paths: use an existing SideStore installation, or follow the current on-phone bootstrap. Phones with Open Minis already installed can use the pinned Minis recovery command; new phones without it are directed to the maintainer’s a-Shell guide. Both continue through official SideInstaller 2.4.1 and SideStore 0.7.0-alpha. Wayfarer's own pairing and everyday location operation happen on the iPhone.

With SideStore already signed in and able to refresh itself, the install page now opens the IPA directly in SideStore. Its optional [Wayfarer source](https://lovie97.github.io/wayfarer/source.json) provides future updates inside SideStore. These supported links remove manual file import; they cannot repair SideStore authentication. The official SideStore 0.7.0-alpha resolved sign-in in one user test. The next observed blocker was Apple’s three-active-app limit; the guide now retires the temporary SideInstaller app after a successful SideStore self-refresh. Full first-time installation and Wayfarer operation remain unverified.

## Development preview

Build 1 passes 28 iOS unit/UI tests, six native-engine tests and six backend tests. Physical iOS 27 installation, pairing, location changes, background behavior and restoration still require device validation. See the [validation record](Wayfarer/VALIDATION.md) and [103-requirement implementation ledger](Wayfarer/IMPLEMENTATION.md). The initial phone-only bootstrap has its own [verification limits](docs/TESTING.md), including fresh devices without Developer Mode.

The release IPA is unsigned; SideStore signs it with the user's Apple Account. No signing certificate, provisioning profile, pairing record or Apple Account credential is supplied by this repository.

## Repository

- `Wayfarer/`: SwiftUI/MapKit app, pinned Rust transport, rebuilt XCFramework, tests and optional first-party backend.
- `docs/`: GitHub Pages installation guide, reviewed setup wrappers and local signing-key handoff helper.
- `research/`: source history, protocol research and the documented feature inventory.

The app adapts the historical MIT-licensed Roam Control Build 29 source. The current proprietary app implementation was not available. Original copyright notices and dependency licenses are retained. Installation-site components are adapted from the MIT-licensed [Toke-n installation guide](https://github.com/lovie97/toke-n-install); see [site notices](docs/NOTICES.md).

Location features require no Wayfarer backend. Public release checks and feedback links point to this repository. Optional analytics/support ingestion remains unconfigured. The guide has no analytics or credential-entry forms.
