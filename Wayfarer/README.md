# Wayfarer

An iPhone location simulation app built with MIT-licensed components. Intended device platform: **iOS 27 or newer**. Location operation runs on the phone through **LocalDevVPN**, with no Mac companion or server required during use.

This is a development build. The simulator build and automated checks validate application behavior, data handling and movement calculations. **On-device pairing, system-wide location changes, restoration and background behavior still require physical iOS 27 acceptance testing.** The included IPA is unsigned and must be signed before installation.

## Features

Build 7 adds version/build-aware update checks, explicit preview-channel selection in build configuration, validated GitHub release/package URLs and **Update with SideStore**. Automatic checks run at most once daily when active (manual checks bypass throttling); failures retain a known update and report the error. Installation is user-confirmed through SideStore and blocked during active/interrupted sessions. Automatic prompts defer while another app flow is open. It adds no signing credentials or location-engine changes. The first upgrade from older versions uses the install guide once.

Build 6 added **Unlock to Refresh Apps** under Wayfarer in Shortcuts. Put it first in a refresh workflow. iOS enforces authentication on the local iPhone before execution; the action itself only returns so the next VPN/SideStore steps can run. It uses no VPN/location commands or credentials and adds no Face ID usage permission. The user’s scheduled locked test showed no authentication prompt and remained locked; this is not a working fix on that device. The published signed shortcut is unchanged; insert this action once manually.

Build 5 added a full-screen waypoint/freehand editor, Undo/Redo, explicit Draw/Move map tools and optional road/path following. Map touches release follow; zoom buttons and the follow arrow keep camera control explicit. A compact joystick offers left/right placement, speed and direction options. Confirmed trip distance drives the system activity ring, and app-owned session controllers receive background updates independently of SwiftUI. Connect VPN opens LocalDevVPN and returns through its callback; it does not claim a verified connection. Auto/Light/Dark appearance and saved routes remain available.

- On-device PIN pairing, device-only Keychain storage, import/replace/remove pairing, expiry guidance and local connection checks.
- Place and coordinate search, map selection, map styles, favourites, recent places and last-location suggestions.
- Fixed-location sessions, walking/driving/cycling directions, custom speeds, pause/resume, reverse and redirect.
- Point and freehand routes, GPX import/export, proportional joystick movement, approximately 5 Hz movement updates and interpolated map markers.
- Confirmed versus unconfirmed restoration, bounded connection recovery, accepted-position checkpoints and explicit recovery after relaunch.
- Regional units, source-aware mainland China correction, backup/restore, reset and onboarding replay.
- Themes, accessibility adaptations, ten language choices, live language switching and right-to-left layout.
- Connection health, local diagnostics, reviewed support uploads, semantic release checking and optional usage statistics. Release checks and feedback links use `lovie97/wayfarer` on GitHub. Optional statistics, country counting and support uploads remain disabled until configured.

See [IMPLEMENTATION.md](IMPLEMENTATION.md) for the implementation ledger and unverified acceptance gates. Source requirements and research are in the parent `research` folder.

## Install with SideStore — iPhone users

Read the [complete SideStore installation guide](SIDESTORE.md). It covers a fresh SideStore setup, installing the supplied IPA from Files, on-device pairing, everyday use, seven-day refreshes and troubleshooting.

If SideStore already works, join Wi-Fi, connect LocalDevVPN, then choose **SideStore → My Apps → +** and select `Wayfarer-0.1.5-unsigned.ipa`. SideStore signs and installs it. Complete Wayfarer's introduction and **Pair This iPhone** flow. No Xcode build or Wayfarer server is required.

The installation kit bundles the IPA, the shared refresh shortcut and an offline guide. The [public install page](https://lovie97.github.io/wayfarer/) uses a-Shell mini → siboot → SideStore 0.7.0-alpha, plus a shortcut for an existing SideStore installation. Fresh phones without Developer Mode remain unverified. SideStore’s official computer-assisted installation and pairing-file repair remain available as fallbacks.

## Build from source — developers only

Requires a Mac with Xcode and XcodeGen. The checked-in native XCFramework was rebuilt from the pinned Rust source. Xcode 26.2 and its iOS 26.2 SDK were used for this development build; deployment is 26.0 for simulator checks, while on-device pairing requires iOS 27. A lower deployment target does not establish location-engine compatibility on older iOS releases.

```sh
./scripts/build.sh simulator
./scripts/build.sh device
```

The device command creates `build/Wayfarer.xcarchive`, `build/Wayfarer-0.1.5-unsigned.ipa` and its SHA-256 checksum. Run `python3 scripts/package-source.py` to create a source archive excluding private configuration and build intermediates. Run `python3 scripts/package-install-kit.py --ipa build/Wayfarer-0.1.5-unsigned.ipa` to bundle the IPA, shared refresh shortcut and offline SideStore installation guide. Each build regenerates translations and records a UTC build timestamp. Open `Wayfarer.xcodeproj` in Xcode to select a development team and sign, or sign the IPA using your usual sideloading workflow. Keep the bundle identifier `app.wayfarer.location` stable across updates to preserve app data.

For local configuration, copy `Configuration/Local.private.xcconfig.example` to `Configuration/Local.private.xcconfig`. This ignored file can set your signing team and optional first-party URLs. The simulator-only entitlements provide an isolated Keychain group for ad-hoc signed tests; do not copy them into a device signing profile.

To rebuild the native engine, install Rust with `aarch64-apple-ios` and `aarch64-apple-ios-sim` targets, then run:

```sh
./scripts/build-pairing-engine.sh
python3 scripts/build-license-notices.py
```

`Cargo.lock` and the `idevice` Git revision are pinned. Generated native intermediates and local signing settings are ignored by Git.

## Verification

```sh
./scripts/test.sh
# Optional live Apple Maps road-planning check (requires network):
xcodebuild -project Wayfarer.xcodeproj -scheme Wayfarer -destination 'platform=iOS Simulator,name=Wayfarer QA' -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG ROAD_SMOKE' -only-testing:WayfarerUITests/WayfarerUITests/testLiveRoadPlanningSmoke test
# Optional Shortcuts discovery/insertion check (isolated QA simulator):
xcodebuild -project Wayfarer.xcodeproj -scheme Wayfarer -destination 'platform=iOS Simulator,name=Wayfarer QA' -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG INTENT_SMOKE' -only-testing:WayfarerUITests/RefreshShortcutDiscoveryTests/testUnlockActionInShortcuts test
cargo test --locked --manifest-path Native/RoamPairingFFI/Cargo.toml
(cd Backend && python3 -m unittest -v test_server.py)
```

The test script uses the `Wayfarer QA` simulator. Set `WAYFARER_TEST_DEVICE` to an Xcode destination if using a different simulator. Unit tests cover route timing, GPX validation, backup policies, coordinate correction, retry limits, signing-key validation and actual simulator Keychain round trips. UI tests exercise onboarding, coordinate selection, manual cycling routes and live Spanish/Arabic switching. No test changes a physical phone's location.

## Optional online services

`Backend/` supplies a separate Python service for explicitly reviewed diagnostics, opt-in event counts, an install-country counter and release metadata. See [Backend/README.md](Backend/README.md). The service base URL and ingestion token are empty, so diagnostics uploads, analytics and country counts are unavailable in this package. Release checks use `https://api.github.com/repos/lovie97/wayfarer/releases`; bug/feature links open `https://github.com/lovie97/wayfarer/issues`. The default `WAYFARER_UPDATE_CHANNEL = preview` includes published preview releases. Change it to `stable` for stable-only builds; drafts, unsupported tags and foreign repositories remain excluded. Forks should replace those two public project URLs with their own.

## Licenses

Original copyright and permission notices are preserved in [LICENSE](LICENSE). Dependency notices are bundled and visible under Open Source Licenses. Some internal file/type names remain for ABI/source continuity. The app's name, icon, bundle identifier, URL scheme and service destinations use Wayfarer identity.
