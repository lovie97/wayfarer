# Roam Control source history and reuse audit

Research date: 4 December 2026. The current upstream documentation was inspected at `b53d785d85955a38cb12b1f53f88e6a1ffe9583f`. No current IPA was decompiled, modified, installed, or redistributed. The historical source was read only after its accompanying MIT license was inspected. No build or device validation was performed in this audit.

## Conclusion

A verifiable MIT-licensed **0.9.0 Build 29** source baseline survives in an early fork and is still retrievable by immutable commit through the original upstream GitHub repository. It contains the SwiftUI application, Rust native bridge source, lockfile, Xcode project, and build script. This gives us both a concrete explanation of the Apple developer-services mechanism and an optional starting point for an attributed derivative of that historical version. It does **not** provide the later proprietary 0.9.9 implementation or full current feature parity.

The recommended technical direction is our own branding, product UI, data model, session state machine, and new feature implementation over the MIT `idevice` protocol library. The historical MIT implementation can be consulted or selectively adapted with its notices preserved. If any source is adapted, describe the result as incorporating MIT-licensed components; do not label the effort a clean-room implementation.

## What exists in the current upstream history

The clone of `https://github.com/seanhowarthdev/Roam-Control.git` exposed 35 commits reachable from normal advertised branches and tags. None contains the app's Swift, Rust, or Xcode implementation. All advertised early release snapshots inspected are documentation/image snapshots with the proprietary license, including:

| Advertised snapshot | Current commit | Result |
| --- | --- | --- |
| v0.9.0-beta.1 | `43e9e1a3ad7f326e6b3b109eedc6287b5c63be48` | Docs/images, proprietary LICENSE |
| v0.9.1 | `78734ca739d16eaa65e8fa1837759b197b36be7a` | Docs snapshot; no source in reachable history |
| v0.9.2 | `1824d015a4c038219809957380e281e995bab845` | Docs/images, proprietary LICENSE |
| Rebuilt public repository | `422436290adbd35ecdb7d9d417b13deb4b9bc45d` | 19 September 2026, “Rebuild public repository for binary distribution” |
| Current main | `b53d785d85955a38cb12b1f53f88e6a1ffe9583f` | 25 November 2026 distribution update |

Therefore checking out today's `v0.9.0-beta.1` tag is not sufficient to obtain the MIT implementation. The historical v0.9.0 release body still says that the release remains an MIT-licensed source snapshot, but the present tag does not match that description. Use the immutable source commit below, not the mutable tag label.

The current [LICENSE](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/LICENSE) restricts current binary modification, reverse engineering and redistribution (subject to applicable law), and expressly preserves rights granted for specific historical versions in section 7. That historical clause is corroboration, not a substitute for the old version's actual license.

## Preserved source and provenance

Read-only local reference clone:

`reference/Roam-Control-MIT`

Origin:

`https://github.com/MrYYeung/Roam-Control.git`

Pinned head:

`0654d132fcf1129f6487173763222bc5a65315cc`

The GitHub forks API lists this fork as created on 6 September 2026, before the binary-only transition. Its commit history contains eight commits attributed to the upstream author. The complete source initially appears in:

`f4db410a3a7a54d2ad2c72a6659e33899869e38d` — “Prepare Roam Control 0.9.0 Build 29 public beta”, 4 September 2026.

The pinned head is “Add README project badges”, 6 September 2026, authored by Sean Howarth. This is not merely a fork maintainer's relicensing claim: the original upstream GitHub API resolves the same commit, author and parent, and the original upstream raw-content URL serves the same MIT license:

- [Original upstream commit](https://github.com/seanhowarthdev/Roam-Control/commit/0654d132fcf1129f6487173763222bc5a65315cc)
- [MIT LICENSE at immutable upstream commit](https://github.com/seanhowarthdev/Roam-Control/blob/0654d132fcf1129f6487173763222bc5a65315cc/LICENSE)
- [Raw MIT LICENSE at immutable upstream commit](https://raw.githubusercontent.com/seanhowarthdev/Roam-Control/0654d132fcf1129f6487173763222bc5a65315cc/LICENSE)
- [Fork source tree at the same commit](https://github.com/MrYYeung/Roam-Control/tree/0654d132fcf1129f6487173763222bc5a65315cc)

Retain the local pinned source and license as evidence if development proceeds; these old commits may become unavailable from remote hosting later. No later fork's source/license has been approved by this audit.

## License scope

At the pinned source commit, `LICENSE:1–21` is the standard MIT license with “Copyright (c) 2026 Roam Control contributors.” It grants use, copy, modification, distribution, sublicensing and sale subject to retaining the copyright and permission notice in copies or substantial portions. The root license applies to that snapshot's own code. It does not grant rights to later proprietary revisions, the current binary, or other authors' independent work.

`THIRD_PARTY_NOTICES.md:5–17` identifies `jkcoxson/idevice` as MIT and points to the exact dependency graph in Cargo.lock. It expressly says third-party packages retain their own licenses. Before shipping, generate notices from the exact dependency versions we build and preserve relevant MIT, Apache, BSD, Unicode and other notices. The audit did not individually verify every transitive package.

Use a new app name, icon, bundle identifier, callback scheme, support destinations and telemetry destination. MIT code permissions do not establish a right to present our product as the original app or to use another developer's infrastructure. Do not carry over Roam's current binary or branding as a shortcut.

## Concrete reusable components

All source paths below refer to commit `0654d132fcf1129f6487173763222bc5a65315cc` in the historical reference.

| Component | Evidence | Value to recreation |
| --- | --- | --- |
| SwiftUI app shell and UI | `RoamControl/App`, `RoamControl/Features` | Working structural reference for map, setup, saved places, settings and recovery |
| Location bridge source | `Native/RoamPairingFFI/src/lib.rs` | C ABI bridge around pairing, tunnel and location simulation, with explicit memory ownership |
| Protocol implementation | `Native/RoamPairingFFI/Cargo.toml:14` | `idevice` pinned to `2bc58aaea40c9ced0167c8e7b512ee13c34c760f` |
| Dependency graph | `Native/RoamPairingFFI/Cargo.lock` | Reproducible historical dependency graph, subject to availability and current build verification |
| Native bridge interface | `Native/RoamPairingFFI/include/roam_pairing.h` | Pairing, matching device announcements, location start/update/cancel API |
| On-device pairing | `RoamControl/Services/Pairing/OnDevicePairingCoordinator.swift` | Pairable-host advertisement, PIN notification, continued task coordination |
| Pairing storage | `RoamControl/Services/Pairing/PairingService.swift` | Keychain storage and RPPairing validation |
| Connection coordination | `RoamControl/Services/Tunnel/LocalDeviceSessionCoordinator.swift` | Bonjour discovery, LocalDevVPN startup, mobile-data guidance, location session lifecycle |
| Walking route engine | `RoamControl/Features/Map/WalkingSimulationController.swift`, `WalkingRoutePlanner.swift` | MapKit route planning, distance interpolation, pause/resume/reverse baseline |
| Recovery model | `RoamControl/Models/SessionRecoveryRecord.swift` | Persistence model for interrupted fixed/walking sessions |
| Build configuration | `RoamControl.xcodeproj`, `Configuration`, `scripts/build-pairing-engine.sh` | Swift app plus Rust static library packaged as XCFramework for arm64 iPhone/simulator |

The native Cargo manifest uses Rust edition 2024 and a `staticlib`. It enables `idevice` features `dvt`, `location_simulation`, `remote_pairing`, `rsd`, `rustcrypto`, `tcp`, and `tunnel_tcp_stack`, plus Tokio multithread runtime/network/time/macros. The Xcode project targets iOS 27.0 and excludes x86_64 simulator architecture. The provided build script defaults to `/Applications/Xcode-beta.app`; our build must use an installed compatible SDK/toolchain and reproduce the native binaries from source.

The historical repository includes prebuilt static XCFramework slices, but they were not executed or independently verified against their source. Rebuilding from inspected source is preferable for our implementation.

## How the historical location mechanism works

Confirmed by the historical MIT source, not inferred from screenshots:

1. The app uses `idevice::remote_pairing::PairableHost` and publishes `_remotepairing-pairable-host._tcp` so iOS Developer Mode Settings can pair with a host advertised by the app. The user supplies the displayed PIN. The resulting RPPairing identity is stored in the Keychain.
2. It discovers `_remotepairing._tcp` announcements exposed through LocalDevVPN and validates the advertisement against the stored pairing identity.
3. The Rust bridge connects to the local peer (default `10.7.0.1`), verifies pairing, requests a TCP listener, and creates a TLS-PSK tunnel using the negotiated encryption key.
4. A user-space TCP adapter reaches RSD (Remote Service Discovery), followed by DVT remote services.
5. `LocationSimulationClient.set(latitude, longitude)` changes the simulated position. The loop polls coordinate changes every 200 ms and refreshes unchanged coordinates every four seconds.
6. On ordinary cancellation, it calls `LocationSimulationClient.clear()` to request restoration.

Exact source: [native session implementation](https://github.com/seanhowarthdev/Roam-Control/blob/0654d132fcf1129f6487173763222bc5a65315cc/Native/RoamPairingFFI/src/lib.rs#L466). The source's use of DVT location simulation is directly verified for Build 29; the same exact implementation inside proprietary Build 105 has not been inspected.

This is a client for Apple's developer-device services. It is not a public application API for arbitrarily setting CLLocation, nor does it change GPS hardware signals. LocalDevVPN provides local transport connectivity; it is not the component issuing the location simulation command.

## Why the historical app cannot be shipped as current feature parity

The historical source covers fixed locations, walking, saved places/history, on-device pairing, LocalDevVPN guidance, interruption recovery, appearance and accessibility, background continued processing and optional analytics. Current functionality adds substantial implementation not present in this baseline:

- Driving and cycling transport modes and their motion models.
- Point-by-point/freehand routes and bend-aware behavior.
- Joystick movement with progressive input and recovery.
- GPX validation, import and export.
- Faster route updates and interpolated map following.
- Backup/restore and copy-based document import compatibility.
- Miles/kilometres settings and custom movement speeds.
- Ten live-switching languages and right-to-left layouts.
- Later diagnostics/support-sharing, update and privacy flows.
- Numerous session, pairing, network-interface and restoration fixes.

Use the separate full feature matrix to specify and test these; this list is only the major delta.

The old Rust bridge's ordinary shutdown explicitly discards the result of `location.clear()` at line 604. That is a concrete reason not to inherit its restoration behavior unchanged: our session manager must distinguish an acknowledged clear, a failed clear and waiting for a fresh genuine location. Current public release notes already describe restoration-acknowledgment improvements. Similarly, the early background-task identifier handling predates documented fixes for re-signed bundle IDs and task registration. These areas need new failure tests and physical-device verification.

## Development recommendation

1. Keep both references immutable: current public docs for parity, historical MIT source for protocol evidence.
2. Build an app under our own identity, using the `idevice` protocol dependency directly or adapting only audited portions of the MIT bridge with attribution.
3. Prove on an owned iPhone: pair, set one coordinate, update it over the same session, clear and verify restoration, then recover from tunnel interruption.
4. Implement the complete current feature matrix on top of a serialized session manager and movement engine.
5. Before distribution, audit the exact shipped dependency notices and signing behavior. Treat current App Store acceptance as unproven: the maintainer reports removal of Build 108 on 25 November 2026.

This audit establishes source availability and technical feasibility. It does not establish that the historical source compiles on this machine, that current iOS accepts every protocol operation, or that background execution can be guaranteed after iOS suspends or terminates the app.
