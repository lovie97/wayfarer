# Development validation — 4 December 2026

## Automated results

| Check | Result | Scope |
| --- | --- | --- |
| iOS unit tests | 28 passed | Movement, GPX, backup validation, coordinate policy, semantic versions, retry policy, pairing import, real simulator Keychain, pairing repair/recovery preservation, pending-start exclusion, ten-language plural/number formatting |
| iOS UI tests | 5 passed | Onboarding, coordinate selection, manual cycling route, largest accessibility text setting, live English → Spanish → Arabic switching |
| Rust tests | 9 passed | Invalid coordinates, rejected/unrecognized replies, accepted versus queued writes, restore-only mode, clear failure/timeout, typed pairing rejection versus transport/device-state failures |
| Backend tests (unchanged, prior run) | 6 passed | HTTP authentication, bodyless install counter, field/category allowlists, support receipt/build timestamp, scheduler categories, retention |
| Additional standalone movement checks (prior run) | 19 passed | Geometry, timing, GPX and suspension behavior |
| Additional standalone data checks (prior run) | 27 passed | Backup/data policy, units and coordinate correction |

Xcode result: `build/Tests-20261205T015919Z.xcresult`. Toolchain: Xcode 26.2, iOS 26.2 SDK, arm64 iPhone simulator. Tests use a dedicated `Wayfarer QA` simulator and isolated Keychain identities. These tests do not execute physical-device location commands.

Prior screenshots cover route-card sizing, accessible controls and Arabic layout/navigation under `build/screenshots/`. Build-2 recovery and Device Setup screenshots are under `build/screenshots/build2/`. With fake recovery data confined to the QA simulator, the normal-size recovery explanation and Open Device Setup action rendered and the action opened setup successfully. The largest-text summary also rendered; lower recovery controls at that size were not visually reached because simulator pointer scrolling was unreliable. No real pairing record or location session was used for this inspection, and simulator preferences were restored.

Translation generation validates all ten languages and format placeholders. The compiler-extracted/explicit-key audit reports no missing interface keys. Dynamic error messages were separately reviewed, and route-point counts use native plural dictionaries. This is coverage validation, not native-speaker proofreading.

## Pairing repair in build 2

A user confirmed that SideStore 0.7.0-alpha installed build 1 on iOS 27, then reported an immediate connection error despite green setup status. The old native code flattened every `validate_pairing` error into an invalid-record message, so that report does not establish the actual transport or authentication failure.

Build 2 reports typed verification failures, distinguishes saved pairing from a live connection, and permits a new on-device pairing while preserving interrupted-session recovery. Failed replacements keep the previous record. Pending session preparation blocks pairing changes and duplicate starts; the regression suspends a test record read and never starts a native session. Pairing still needs the user's Settings confirmation.

## Release limits

The device package is an **unsigned development IPA**. It needs a signing identity/provisioning or a compatible sideloading service. No physical-device install or location command was performed by the automated checks. The user-confirmed build-1 installation is separate evidence; build-2 device outcomes remain pending.

The Release device archive succeeded with the installed SDK. The IPA contains `app.wayfarer.location` version 0.1.1 (build 2), the rebuilt native engine, ten language resources and bundled license notices. Build timestamps are written before signing and remain intact when a package is later re-signed. Package checks and the SHA-256 checksum accompany the artifact.

Physical iOS 27 acceptance remains outstanding for pairing, actual location writes and DVT acknowledgments, restoration, Wi-Fi/cellular handoff, background/lock behavior, tunnel interruptions, VPN coexistence and re-signed document picking. See `IMPLEMENTATION.md` and the original 103-item acceptance checklist.

The optional service base URL and ingestion token are empty: support uploads, analytics and install-country counting are unavailable. The backend was tested locally and was not deployed. Public release checks and bug/feature links are configured for `lovie97/wayfarer` on GitHub. Release checks ignore prereleases, including this development preview. These public project links do not enable the optional ingestion service.
