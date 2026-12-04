# Roam Control feature-parity specification

Audit date: 4 December 2026. Target: an independently written **iPhone-only, iOS 27+** app. Reference: Roam Control 0.9.9 Build 105, using public documentation at commit `b53d785d85955a38cb12b1f53f88e6a1ffe9583f`. Build 108 is described as carrying forward Build 105 features with distribution/privacy wording changes; it is no longer publicly available.

This is a requirements and acceptance checklist, **not a claim that an alternative has been implemented or that any feature has been tested on a device**. Every unchecked item is unimplemented/unverified in this audit. “Documented” means the maintainer describes it; it does not mean independently observed in a running app. Screenshot observations provide supplementary UI evidence, not execution proof. The public repository does not expose the current implementation, so complete undocumented behavior cannot be established from these materials alone.

## Evidence key

All line references below refer to the pinned commit, not a moving branch. Links open the full file; append `#L<number>` for a particular line.

| Key | Pinned source |
| --- | --- |
| C | [CHANGELOG.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/CHANGELOG.md) |
| U | [Documentation/UserGuide.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/Documentation/UserGuide.md) |
| P | [Documentation/Privacy.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/Documentation/Privacy.md) |
| I | [Documentation/Installation.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/Documentation/Installation.md) |
| R | [README.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/README.md) |
| V | [Documentation/PersonalVPN.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/Documentation/PersonalVPN.md) |
| VC | [Documentation/VPNCompatibility.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/Documentation/VPNCompatibility.md) |
| CR | [Documentation/CurrentRelease.md](https://github.com/seanhowarthdev/Roam-Control/blob/b53d785d85955a38cb12b1f53f88e6a1ffe9583f/Documentation/CurrentRelease.md) |

Status markers: **D** = documented current behavior, including earlier additions with no documented removal; **S** = visible in a repository screenshot whose exact release is not assured; **Q** = incomplete or conflicting public description, requiring an explicit implementation decision and device validation. Acceptance criteria below translate the evidence into our proposed testable requirements; invented numeric tolerances are deliberately avoided.

## A. Installation, onboarding and pairing

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | A01 | Run on a physical iPhone with iOS 27+, Developer Mode and LocalDevVPN. Show actionable setup states for missing prerequisites. Verify installation on a real iOS 27 device. | D: I:22–27; C:72 |
| [ ] | A02 | Four-page first-run introduction with progress and continuation; expose optional usage-statistics choice before completion, default off. Completion is persisted. | D: U:9,137; S: welcome/privacy images |
| [ ] | A03 | Offer an on-device “Pair This iPhone” flow and Local Network permission explanation. Successfully pair without a computer in ordinary use. | D: U:10–15 |
| [ ] | A04 | Show “Get Settings ready” before starting the timed pairing attempt; explain Settings → Privacy & Security → Developer Mode and six-digit code entry. The timer must not begin merely on viewing preparation. | D: C:220–224; U:12–13 |
| [ ] | A05 | Store successful pairing in device-only Keychain and reuse across launches; no pairing record or PIN upload. | D: U:17; P:13,17 |
| [ ] | A06 | Pairing expiry notification and phase-aware errors distinguish waiting for Settings, PIN display, record save, and session preparation. Provide direct retry; diagnostics identify expiry. | D: C:222–225,355–358 |
| [ ] | A07 | Pairing management supports Import Existing File, Replace Pairing File, Remove Pairing, and retry. Reject a discovered device that does not match the saved record and offer refresh/re-pair guidance. | D: C:226; U:174–176; Q: accepted file format/schema not in current docs |
| [ ] | A08 | Provide LocalDevVPN install link and open-app actions from setup/help. Returning from LocalDevVPN resumes the pending operation without an accidental new session. | D: U:14–15,49–50; C:254 |
| [ ] | A09 | Independent sideloaded distribution works in SideStore and compatible signing environments. Stable app identity preserves local data on normal updates. | D: I:37–49 |
| [ ] | A10 | LiveContainer compatibility instructions cover Fix Local Notifications before first launch. Notification return targets the correct contained instance. | D: I:54–69 |

## B. Discovery and connection lifecycle

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | B01 | On Wi-Fi, immediately attempt discovery through LocalDevVPN; already connected tunnels do not show mobile-data instructions. | D: U:44–50 |
| [ ] | B02 | If discovery fails, open LocalDevVPN and then expose “Still Connecting,” retry, and open-VPN actions. Pending location/route selection survives the round trip. | D: U:49–50 |
| [ ] | B03 | On cellular startup, guide temporary mobile-data off, auto-detect the local connection, offer Continue fallback, then guide mobile-data on and Done. The active session can continue over restored cellular connectivity. | D: U:54–65 |
| [ ] | B04 | Detect stale announcements and paired/discovered device mismatch; guide LocalDevVPN off/on refresh, then record removal/re-pair if needed. | D: U:170–176 |
| [ ] | B05 | Maintain and reuse an established secure session while changing fixed position or choosing a subsequent destination. | D: U:40,99 |
| [ ] | B06 | Correctly select the device connection interface when a compatible Personal VPN is active alongside LocalDevVPN. Verify both connection health and ordinary internet access. | D: C:88–91; V:9–32 |
| [ ] | B07 | Explain Personal VPN coexistence versus Device VPN conflict; provide practical conflict troubleshooting. The external internet VPN is optional. | D: C:253,334–336; V:3–7,42–54 |
| [ ] | B08 | Recover interrupted connections while the app is executing; surface actionable states when reconnection fails. Do not promise recovery while iOS suspends/terminates the app. | D: C:64–68; CR:15–18 |

## C. Place selection and map interaction

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | C01 | Search places with live results, select readable place/address, and clear the search field after selection. | D: U:23,29; C:412 |
| [ ] | C02 | Parse manual latitude/longitude such as `51.50740, -0.12780`; reject malformed/out-of-range values with clear feedback. | D: U:24; C:59; Q: complete accepted grammar is unspecified; rejection behavior is our acceptance requirement |
| [ ] | C03 | Tap map to select a precise pin; close clears selection; copy copies readable place/address; add/remove favourite from selected-place UI. | D: U:25,29; S: fixed-location image |
| [ ] | C04 | Choose a favourite, recent location, or offered last-used location. Selecting any uses the same location/session pipeline. | D: U:26–27 |
| [ ] | C05 | Standard, satellite and hybrid map styles. Persist style and include it in app backup. | D: U:129; C:300 |
| [ ] | C06 | Recenter on real location when simulation is inactive and face north. During active movement, use a control to follow the simulated position. Do not present simulated Core Location data as independently measured real GPS. | D/Q: U:106 conflicts with newer simulated-follow behavior in C:169–175 |
| [ ] | C07 | Compass appears after map rotation, displays cardinal directions and resets north. | D: U:107 |
| [ ] | C08 | Status control opens device/connection setup; saved-places and settings controls remain reachable across planning/session states. | D: U:108–110; C:374 |
| [ ] | C09 | Collapsible location and route-planning cards; responsive placement and route framing keep endpoints clear of overlaid controls. | D: C:310–314,176 |
| [ ] | C10 | Follow simulated location on movement start; map drag breaks follow; pinch zoom can preserve follow; recenter resumes it. Preserve user zoom, heading and pitch where appropriate. | D: C:169–175 |
| [ ] | C11 | Smooth displayed movement by interpolation around display-frame cadence, distinct from device write cadence. Use suitable initial camera distances per movement mode. | D: C:167–175 |

## D. Fixed location, stop and restoration

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | D01 | Start a selected fixed location with one action, connection guidance where needed, and clear inactive/connecting/active state. Merely choosing a place does not start it. | D: U:31–40 |
| [ ] | D02 | Update an active fixed location without tearing down the established secure session. Verify reported position in a separate observation app. | D: U:40 |
| [ ] | D03 | Stop & Restore requires explicit confirmation and sends the operation to clear simulation; show restoration pending/completed/failed distinctly. Keep foreground guidance during restoration. | D: U:42; C:247,327–328 |
| [ ] | D04 | Explain that other apps can briefly show stale simulated data while iOS reacquires real location. Confirm restoration with a fresh real-location observation in testing. | D: C:247; U:178–180 |
| [ ] | D05 | Do not expose an accidental-stop control in the Dynamic Island; in-app session control remains accessible. | D: U:42 |
| [ ] | D06 | Cover timezone behavior while simulating and after restoring. Measure what the app and OS actually change; avoid promising an independently configurable timezone feature. | D/Q: C:360–364 says “improved timezone handling/restoration,” without mechanism or exact effect |

**State correctness gate (our implementation requirement):** “Active” must mean the location operation has succeeded at the transport/protocol level; an elapsed timer or optimistic UI update is insufficient. “Real location restored” must not merely mean a stop button was tapped or the socket closed. If a protocol operation has no positive acknowledgment, expose that limitation and verify through observation. Roam's public docs do not reveal its exact acknowledgment rules, so this gate must not be described as a reverse-engineered internal detail.

## E. Route planning and movement engine

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | E01 | Walking, Driving and Cycling route modes, with appropriate Apple Maps routing request for each. Verify real routing availability and failure paths on the selected SDK/region. | D: C:145–153 |
| [ ] | E02 | Preview route geometry, origin/destination, distance, estimated duration and arrival time before start. | D: U:83–87; S: preview image |
| [ ] | E03 | Walking pace selection and custom walking/cycling/driving speeds. Changes update estimates and live speed presentation. Exact ranges/defaults require validation. | D: C:45,61–62; U:86; S: Relaxed/Normal/Brisk preview |
| [ ] | E04 | Plan a route from an already active simulated position; a new destination reuses the session. | D: C:348,371; U:99 |
| [ ] | E05 | Pause holds the current simulated point; resume continues from that point; stop uses confirmed real-location restoration. Verify all three route modes. | D: U:91–94; C:149 |
| [ ] | E06 | Show mode-specific status, progress, current speed, remaining distance/time and arrival estimate during movement. | D: C:149,62; S: active-walking image |
| [ ] | E07 | At destination, offer mode-specific route back, new destination, or Stop & Restore. Route back traverses the journey in reverse. | D: U:96–100; C:153 |
| [ ] | E08 | Support reversing or redirecting active route sessions as advertised; clarify exact timing/state restrictions through app observation. | D/Q: R:76 advertises active reverse/redirect; U documents reverse only at destination |
| [ ] | E09 | Driving motion includes acceleration, cruise, deceleration, destination braking, slowdown near manoeuvres and pauses at selected manoeuvres. Match functional behavior; exact constants are not public. | D: C:150 |
| [ ] | E10 | Cycling automatic speed responds to route and slows for approaching manoeuvres. | D: C:151 |
| [ ] | E11 | Manual/freehand routes support the selected movement mode and bend detection for driving/cycling responses. | D: C:152 |
| [ ] | E12 | Location writes during routes occur around five times per second; motion is calculated independently of visual interpolation. Test progression and cadence under foreground/background load. | D: C:167–168 |
| [ ] | E13 | Route-unavailable and route-request-failure states are understandable and allow manual routing or retry without corrupting an existing session. | D: C:60,347; failure fallback acceptance is our requirement |

## F. Manual drawing and GPX

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | F01 | Point-by-point manual route creation with point count, Undo, use route and cancel. Endpoints and connecting geometry are visible. | D: C:347–349; S: manual-route image |
| [ ] | F02 | Allow intermediate waypoints while retaining a previously selected destination as the endpoint. When drawing without a locked destination, the last point becomes the destination. | D: C:349; S: manual-route image |
| [ ] | F03 | Points/Freehand mode selection. One finger draws freehand; two fingers pan, zoom and rotate. Outside freehand mode, normal map pin selection works. | D: C:306–308,315 |
| [ ] | F04 | Freehand Undo removes one stroke. Start/end markers and route preview remain coherent after undo/cancel/use route. | D: C:309,313–314 |
| [ ] | F05 | GPX import accepts track and route data with the current movement mode; validate and clean coordinates before use. | D: C:180–182 |
| [ ] | F06 | Reject multiple separate track segments instead of connecting unrelated tracks. Present an actionable import error. | D: C:183,186 |
| [ ] | F07 | Export prepared routes as standard GPX 1.1 track data using the iOS document/share interface; handle failed exports. | D: C:184–186 |
| [ ] | F08 | Copy-based document picking works for GPX and backup import in re-signed/paid-certificate installations; selection returns to the app. | D: C:99–104 |

## G. Joystick

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | G01 | Open joystick directly from map; begin from an active simulated location or establish a new session. | D: C:157–160 |
| [ ] | G02 | Drag controls direction, with progressively variable speed by input displacement; releasing input stops manual progression without silently restoring GPS. | D: C:158–159; release behavior is an implementation criterion requiring observation |
| [ ] | G03 | Show joystick speed in chosen mph/km/h and write location around five times per second with smooth visual interpolation/follow. | D: C:163,167–175,195 |
| [ ] | G04 | Do not add every intermediate point to normal location history. Persist periodic position checkpoints for interruption recovery. | D: C:161,240 |
| [ ] | G05 | Joystick participates in Stop & Restore and recovery flows. Exact recovery action wording/continuation semantics need confirmation. | D/Q: C:162,240–241 |

## H. Units and coordinate compatibility

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | H01 | Miles/Kilometres preference defaults from device region and controls distances and mph/km/h across route and joystick UI. | D: C:188–196 |
| [ ] | H02 | Imperial uses yards below 0.25 miles and miles above; metric uses metres below 1 km and kilometres above. Establish boundary rounding consistently. | D: C:192–193; exact equal-boundary formatting is unspecified |
| [ ] | H03 | Location compatibility offers Off, Automatic, Force Correction for Mainland China coordinate issues. Validate known coordinates against actual rendered/received positions. | D: C:317–323 |
| [ ] | H04 | Apply correction only to the final simulated device coordinate; the map marker remains at the user-selected map coordinate. Keep manually entered coordinates unchanged under Automatic. | D: C:319–323 |
| [ ] | H05 | Persist route units and location compatibility in preferences and backups. Avoid accidental repeat conversion on resume/import/update. | D: C:196,300; repeat-conversion protection is our acceptance requirement |

## I. Background execution and interrupted-session recovery

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | I01 | Active sessions can continue while another app is foregrounded, subject to iOS execution limits. Report task progress using the applicable background mechanism and Dynamic Island presentation. | D: U:93,131–133; C:66–67 |
| [ ] | I02 | On unclean termination, next launch explains that the previous location session may still be active. Offer recovery choices without starting automatically. | D: U:118–125 |
| [ ] | I03 | Resume fixed location by reconnecting to the saved position. | D: U:120 |
| [ ] | I04 | Persist route type/checkpoint and regenerate remaining route from last saved point. Offer Resume Walking/Driving/Cycling appropriately. | D: C:237–239 |
| [ ] | I05 | Persist joystick checkpoint; restore a useful interrupted location with mode-appropriate copy/icons. | D: C:240–241 |
| [ ] | I06 | “Restore Real Location” reconnects only to clear simulation; “My Real Location Is Already Back” clears recovery data without reconnecting. | D: U:122–125 |
| [ ] | I07 | Test loss of tunnel, app background, screen lock, suspension, force-quit, process termination, relaunch and restoration separately. Clearly distinguish a recoverable interruption from a completed stop. | D/Q: C:64–67; U:118–125; matrix is our test requirement, not a promise of survival in every case |

## J. Saved places, backups and reset

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | J01 | Favourites persist until deleted/reset, can be renamed, deleted by swipe, and reordered. | D: U:109,147; C:413 |
| [ ] | J02 | Recent location history contains the 30 most recently used locations; supports reselect and swipe delete. | D: U:109,148 |
| [ ] | J03 | Backup export includes favourites, history, appearance, map style, location compatibility, route units and other specifically supported preferences. Round-trip included values. | D: C:196,213,215,300 |
| [ ] | J04 | Exclude pairing records, analytics consent/identity, active/interrupted-session state, and diagnostics. Warn that backups include saved place names and coordinates. | D: C:214,216,301 |
| [ ] | J05 | Validate imported backup schema/preferences, including route units; provide clear included/excluded data UI and copy-based document import. | D: C:211–216,99–104; complete schema not publicly documented |
| [ ] | J06 | Replay Introduction leaves user data intact. Reset clears pairing, favourites, history, preferences and statistics ID, returns to onboarding, and leaves LocalDevVPN installed/configured. | D: U:149–152 |
| [ ] | J07 | If implementing the reference install counter, reset preserves its successful-report flag. Reinstallation may count as a new installation. | D: C:275; P:59 |

## K. Diagnostics, support, help and updates

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | K01 | Connection Health exposes pairing, LocalDevVPN, location-session, restoration, current-location, scheduler, and location-write state/failure information. | D: C:245–250,382–383; S: connection-health image |
| [ ] | K02 | Run Connection Check tests saved pairing and local paired-device visibility without starting, changing or stopping simulation. Verify this invariant during an active route. | D: C:249; S: connection-health image |
| [ ] | K03 | Copy Diagnostics copies a readable snapshot locally; do not include pairing keys/PINs. | D: C:417; U:188; S: connection-health image |
| [ ] | K04 | Share/Manual Diagnostics shows exactly what will/will not be sent for review and requires explicit submission; successful upload returns a short support code and retention disclosure. | D: C:250–252,350; P:15; S: connection-health image |
| [ ] | K05 | Provide pairing help, LocalDevVPN install link, Other VPNs guidance and restoration troubleshooting. | D: C:247,253–254; U:170–188 |
| [ ] | K06 | Report a Bug and Request a Feature open matching issue forms for our project. About supplies an in-app guide to selection, maps, sessions, routes, pairing, recovery and support. | D: U:114; C:143 |
| [ ] | K07 | Automatic and manual stable-release checks; ignore draft/prerelease versions; use semantic version for comparison and dismissal, with optional build metadata. A dismissed release does not suppress a newer one. | D: C:286–290,333,351,384–385 |
| [ ] | K08 | Present update availability with a dedicated in-app panel and link to the applicable distribution channel. | D: C:142,385 |
| [ ] | K09 | About/diagnostics display app version, build and original build timestamp, generated per build and unaffected by later re-signing. Validate release packaging against stale metadata. | D: C:108–109,289,340–341; S: settings image |

## L. Appearance, accessibility and localization

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | L01 | Automatic/light/dark theme, persisted preferences and consistent native presentation across maps, cards, setup, movement, recovery and settings. Own branding and original visual design may satisfy functional parity. | D: U:129; C:136–143 |
| [ ] | L02 | Dynamic Type, VoiceOver and Reduce Motion support. At accessibility sizes, cards/dialogs scroll and every action remains reachable. | D: U:129 |
| [ ] | L03 | Ten languages: English, Hebrew, Arabic, Simplified Chinese, Traditional Chinese, Japanese, Vietnamese, French, German, Spanish; plus System Default. | D: C:42 |
| [ ] | L04 | Immediate switching without restart; correctly distinguish Chinese scripts; English language title, native subtitle and selected indicator in language picker. | D: C:52–54 |
| [ ] | L05 | Arabic/Hebrew right-to-left layout while isolating pairing codes and technical text correctly. Locale-aware values/plurals, translated notices and flexible speed-label sizing. | D: C:50–54 |
| [ ] | L06 | Translate permission strings and app-name resources as well as in-app content. The reference reports 831 catalogue entries and six resources per new language; these are coverage clues, not required counts for our implementation. | D: C:50 |

## M. Privacy and optional backend features

These are genuine parts of the reference application's documented feature set. They should remain in the parity scope even if a later product decision intentionally omits analytics. They require our own service/endpoints, not calls to the original maintainer's service.

| Done | ID | Requirement and acceptance criterion | Evidence |
| --- | --- | --- | --- |
| [ ] | M01 | Keep saved places, history, preferences, GPX content and pairing data local; pairing in device-only Keychain. Never include sensitive location/route/PIN/key/Apple-ID/device-name content in routine analytics. | D: P:5–17 |
| [ ] | M02 | Optional anonymous usage statistics off by default; explicit onboarding/settings consent; existing consent persists on upgrade. Privacy Details/What Is Shared explains fields and destinations. | D: P:19–23; U:137–143 |
| [ ] | M03 | If enabled, send only fixed activity/version/build/time/iOS and bounded failure/scheduler/keep-alive categories. Include driving/cycling session events; no raw error messages or arbitrary diagnostics. | D: P:25–39; C:279; U:139 |
| [ ] | M04 | Generate random local installation ID only for optional analytics and send SHA-256 hash; no per-launch session ID. Opt-out blocks new events, cancels requests where possible and deletes ID; re-enable generates new ID. | D: P:41–47 |
| [ ] | M05 | Suppress known harmless sideload scheduler noise; deduplicate recoverable telemetry by failure signature including scheduler/configuration state. | D: C:279–282 |
| [ ] | M06 | Separate one-per-install country count after onboarding, independent of analytics toggle: bodyless authenticated HTTPS, derive country transiently from connection IP, retain aggregate country totals only, exclude endpoint from ordinary access logging. | D: P:49–59; C:264–275 |
| [ ] | M07 | Country-count failure retries on a later foreground activation; success flag prevents repeat reports and survives app reset. Accept VPN exit-country effects. | D: P:57–59 |
| [ ] | M08 | Use narrow first-party HTTPS senders; optional analytics live database retention is 90 days in reference. State accurate retention for our actual services and separately document diagnostics retention. | D: P:61–71; C:252 |

## Historical behaviors and deliberate scope boundaries

- **App identity migration:** Roam's 0.9.4 → 0.9.5 transition offered Restore Backup/new setup, re-pairing, privacy choice, and Create Backup/Continue Without Backup/Not Now update actions (C:198–207). This is a historical migration for its old identifiers, not a recurring feature of a fresh app. Supporting import of an authentic user-exported Roam backup is a separate compatibility requirement; the exact latest schema must be determined before promising it.
- **TelemetryDeck:** used by 0.9.3 and earlier, removed in favor of first-party usage reporting in 0.9.4+ (P:65–73). Do not reproduce an obsolete third-party destination.
- **One-second route cadence:** superseded by approximately five writes per second in 0.9.5 (C:167). It is historical, not current parity.
- **Build-number-based updates:** superseded by semantic version checks; special Build 91/92 release-title wording supported older clients (C:111–114,284–290). Our app needs sane versioning, not Roam-specific release titles.
- **Walking-only UX:** the User Guide and several screenshots are older than the Driving/Cycling/Joystick additions. Apply generalized 0.9.5+ behavior over outdated walking-only wording. The checked-in settings screenshot visibly says 0.9.0 Build 29.
- **App Store/TestFlight:** current documents report removal after Apple's re-evaluation, with Build 105 sideloading restored (R:1–15; CR:25–42). Recreating functionality does not establish future App Store eligibility.
- **VPN service hosting:** Personal VPN and strongSwan instructions document optional external coexistence. Roam is not itself a commercial internet VPN service (V:7,78–82). Reproducing compatible networking and useful help is in scope; running a paid VPN network is not evidenced as an app feature.
- **Promotional assets:** screenshots and the app icon document the reference. Feature parity does not require copying the app's name, icon, exact layouts, wording or visual assets.

## Evidence gaps to resolve before claiming complete parity

1. **Device behavior:** no runtime tests were performed in this audit. On-device pairing, simulation writes, background continuation, reconnect and real-location restoration are release gates.
2. **Exact session protocol and acknowledgment:** current docs describe secure sessions and behavior, not transport implementation, packet grammar, acknowledgment rules, timeouts, retry/backoff, checkpoint intervals or cancellation races.
3. **Speed implementation:** numeric pace presets, custom-speed bounds, driving acceleration/braking constants, turn thresholds and stop durations are not documented. Joystick dead zone/curve/max speed and release semantics also need black-box observation or independently chosen specifications.
4. **Route reversal/redirect:** README claims active reverse/redirect; guide describes reverse at arrival. Need to verify exact controls and preserved state.
5. **Recovery geometry:** documentation says regenerate remaining route. It does not explain whether imported/manual geometry is retained exactly, re-routed, or shortened by polyline progress.
6. **GPX grammar:** multiple separate segments rejected, but precise handling of empty segments, timestamps, elevation, duplicate points, huge documents, namespaces and mixed route/track files is unspecified.
7. **Coordinate compatibility:** public docs describe correction behavior but do not identify mathematical conversion, geographic boundary, coordinate grammar or whether Force applies to manually typed values.
8. **Timezone effects:** changes are asserted in release notes but no exact user-visible control or OS behavior is stated. Measure separately from position changes.
9. **Backup/pairing formats:** exact schemas and compatibility rules are not present in current docs. Do not assume export interoperability from similar UI labels.
10. **Manual diagnostic payload/retention:** review/support code behavior is documented, but full current whitelist and numeric retention are not supplied here. Design and disclose ours explicitly.
11. **Background API limits:** Dynamic Island presentation is not itself evidence of indefinite background execution. Test actual runtime suspension/termination behavior and accurately label stalled sessions.
12. **Map provider network behavior:** privacy wording focuses on what Roam sends to its own services. Native map search/routing can involve Apple services; avoid converting “local app data” into an unsupported claim of offline/no-network maps.

## Screenshot evidence reviewed

Current README links to `roam-welcome.png`, `roam-fixed-location.png`, `roam-walking-preview.png`, `roam-manual-route.png`, and `roam-connection-health.png` under `Documentation/Images/README/`. Additional checked-in `settings.png`, `walking-active.png`, and `privacy.png` were reviewed. Observed controls supplement the documentation: four onboarding pages; favourite/copy/clear selected place; route preview distance/duration/arrival with Relaxed/Normal/Brisk; manual point count/Undo/Use Route/Cancel; active route progress/pause/stop; restoration/current-place/coordinates/area sections; non-destructive connection check; local Copy Diagnostics versus reviewed upload/support code. Screenshot ages are not uniformly documented and must not override newer changelog entries.

## Minimum device acceptance matrix

Use the IDs above as a traceability ledger with implementation location, test date, device/iOS build, installation method, observed result and remaining issue. Mark an item passed only after its relevant runtime acceptance criterion succeeds.

- **Location engine:** fixed start/update/restore; each route mode start/pause/resume/arrival/reverse/redirect; manual and GPX route; joystick and release; out-of-range input; failure response.
- **Connectivity:** Wi-Fi with tunnel on/off, cellular startup handoff, stale announcement, mismatched record, imported pairing, expired PIN, compatible Personal VPN, competing Device VPN.
- **Lifecycle:** foreground, background behind another app, screen lock, tunnel restart, suspension, force-quit, relaunch and explicit recovery choice; failed stop followed by retry; stale GPS after successful clear.
- **Data:** favourite rename/reorder/delete, history cap, joystick history behavior, backup round-trip and exclusions, malformed backup/GPX, copy-based picker under chosen signing methods, reset boundaries.
- **Presentation:** all languages, RTL with PIN/coordinates, both Chinese scripts, regional units at thresholds, large text, VoiceOver, Reduce Motion, map follow/pan/pinch and overlays.
- **Privacy/support:** no analytics before consent, opt-out cancellation/ID deletion, country-counter one-time/retry/reset semantics if included, redacted diagnostic review, local copy, explicit upload and support code.

Until these gates pass, describe the work as a feature specification or partial implementation rather than “every feature recreated.”
