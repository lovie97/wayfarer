# Development validation — 4 December 2026

## Route and session improvements — version 0.1.2, build 4

Build 4 separates Set Location (hold a fixed place) from Plan Route (select a travel mode and preview movement). Selected-location details can collapse; route details shrink automatically on start. A persistent status bar exposes pause/resume and Stop & Restore independently of the map selection. Preview bookmarks save named routes with coordinates, source, destination, mode and speed; the library supports reopening, renaming and deletion. Backup format 2 includes saved routes and accepts format-1 backups with an empty route library. Route data and speed bounds are validated before import or mutation.

The route Speed slider remains usable while moving or paused, within the selected mode's existing range. Speed changes retain the current route/progress and update recovery checkpoints. New previews cannot overwrite an existing movement checkpoint. The iOS continued-processing activity title/subtitle now show route mode, ETA/time remaining, pause/reconnection state or restoration. Activity text is throttled during progress and refreshed when a speed drag ends. This uses the existing system-managed activity, with no new widget extension, app identity or permission. No frame-rate benchmark was recorded.

The full suite passed 34 unit tests and 6 UI tests (40 total): `build/Tests-20261205T051611Z.xcresult`. Coverage includes route persistence/relaunch, rename/delete, old-backup migration, corrupt route rejection, mode speed limits, ETA pause/reconnection behavior, Set Location versus Plan Route, location collapse/expand and saved cycling-route reopening. An isolated DEBUG-only active-route fixture exercises speed while paused and persistent restore controls without starting a worker, VPN, pairing or native location command. The final speed-checkpoint guard is covered by the focused route-experience and active-route checks in `build/Experience4-Final.xcresult`.

The app's physical-device pairing, live speed changes, Dynamic Island rendering, pause/resume, background behavior and confirmed restoration still need iOS 27 acceptance after installation. Simulator fixtures do not establish these hardware outcomes. Haptics require physical-device review; they are suppressed with Reduce Motion and while the app is not active. The native Rust engine and backend were not changed or rerun for this release.

## UI refinement — build 3

Build 3 introduces a rounded Wayfarer header, a shared warm-light/charcoal-dark surface palette, adaptive teal/mint accents, illustrated travel-mode buttons inside the location panel, larger location-copy targets, clearer route metrics and a direct map-style menu. Auto, Light and Dark remain available in Settings. The route collapse button now announces Expand or Collapse correctly. New text is included in all ten language catalogs. Native map rendering, location transport, pairing, route timing and simulation scheduling were not changed.

The final source passed 28 unit tests and 5 UI tests with no failures: `build/Tests-20261205T043640Z.xcresult`. A simulator build also succeeded. The UI checks include coordinate selection, manual cycling routes, largest accessibility text and English → Spanish → Arabic switching. Manual simulator inspection verified Light and Dark themes, standard/hybrid map switching, manual route creation and the route detail collapse control. Simulator screenshots show an unpaired simulator; disabled location-start buttons are expected.

Before the changes, iPhone Mirroring was used to inspect the installed app and exercise coordinate search, saved-place browsing, manual route creation and route preview. No physical-device location start, stop, pairing or replacement was performed in this pass. The Release iPhone archive succeeded and its IPA was verified as version 0.1.1, build 3, bundle identifier `app.wayfarer.location`, with ten language catalogs. Build 3 still needs signing/installation and on-device acceptance. Performance was assessed visually; no frame-rate benchmark was recorded.

## Automated results — build 2 and earlier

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
