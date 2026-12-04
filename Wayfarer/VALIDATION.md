# Development validation — 4 December 2026

## Automated results

| Check | Result | Scope |
| --- | --- | --- |
| iOS unit tests | 23 passed | Movement, GPX, backup validation, coordinate policy, semantic versions, retry policy, pairing import, real simulator Keychain, ten-language plural/number formatting |
| iOS UI tests | 5 passed | Onboarding, coordinate selection, manual cycling route, largest accessibility text setting, live English → Spanish → Arabic switching |
| Rust tests | 6 passed | Invalid coordinates, rejected/unrecognized replies, accepted versus queued writes, restore-only mode, clear failure/timeout |
| Backend tests | 6 passed | HTTP authentication, bodyless install counter, field/category allowlists, support receipt/build timestamp, scheduler categories, retention |
| Additional standalone movement checks | 19 passed | Geometry, timing, GPX and suspension behavior |
| Additional standalone data checks | 27 passed | Backup/data policy, units and coordinate correction |

Xcode result: `build/Tests-20261204T221858Z.xcresult`. Toolchain: Xcode 26.2, iOS 26.2 SDK, arm64 iPhone simulator. Tests use a dedicated `Wayfarer QA` simulator and isolated Keychain identities. These tests do not execute physical-device location commands.

Screenshots were inspected for route-card sizing, accessible scroll controls and Arabic layout/navigation. Current images are under `build/screenshots/` (`cycling-route.png`, `large-text.png`, `arabic.png`, `onboarding.png`).

Translation generation validates all ten languages and format placeholders. The compiler-extracted/explicit-key audit reports no missing interface keys. Dynamic error messages were separately reviewed, and route-point counts use native plural dictionaries. This is coverage validation, not native-speaker proofreading.

## Release limits

The device package is an **unsigned development IPA**. It needs a signing identity/provisioning or a compatible sideloading service. No app was installed on the discovered physical iPhone and its location was not changed.

The Release device archive succeeded with the installed SDK. The IPA contains `app.wayfarer.location` version 0.1.0, the rebuilt native engine, ten language resources and bundled license notices. Build timestamps are written before signing and remain intact when a package is later re-signed. Package checks and the SHA-256 checksum accompany the artifact.

Physical iOS 27 acceptance remains outstanding for pairing, actual location writes and DVT acknowledgments, restoration, Wi-Fi/cellular handoff, background/lock behavior, tunnel interruptions, VPN coexistence and re-signed document picking. See `IMPLEMENTATION.md` and the original 103-item acceptance checklist.

The optional service base URL and ingestion token are empty: support uploads, analytics and install-country counting are unavailable. The backend was tested locally and was not deployed. Public release checks and bug/feature links are configured for `lovie97/wayfarer` on GitHub. Release checks ignore prereleases, including this development preview. These public project links do not enable the optional ingestion service.
