# Install-page verification

Updated 5 December 2026 for guide revision 17 and Wayfarer 0.1.5 (build 7). The application is a development preview.

## Guide 17: updates through SideStore

Guide 17 targets Wayfarer 0.1.5, build 7. It adds automatic foreground checking, manual Settings → Updates checks, version/build-aware preview discovery, Update with SideStore, signing/confirmation, session Stop & Restore requirements and release/guide fallbacks. Users on build 6 or earlier are told to install the current IPA once to obtain the fixed updater; subsequent published releases can use the in-app handoff. Keeping the existing app and SideStore account is explicit. This is not silent app replacement or push delivery while the app is closed. Refresh signing and app updates remain distinct.

The three core refresh setup steps and unchanged signed shortcut are retained. The new unlock action is now documented as experimental: the user added it and reported no Face ID/passcode prompt while the phone remained locked. It is removed from required setup, and unlocked manual refresh is the current working path. Local browser checks passed at 375 and 1440 pixels and offline at 375 pixels, including the new update flow, one-time old-build upgrade, three core refresh steps, the failed unlock-action status and no overflow, page errors or missing local resources. Evidence is under `Wayfarer/build/site-checks/guide17/`. Native links and shortcuts were not executed by the browser checks. In-app SideStore installation, signing and data preservation after this new handoff still need an iPhone acceptance run.

## Guide 16: system unlock checkpoint

Guide 16 targets Wayfarer 0.1.4, build 6. Refresh setup now has four steps: select the VPN actions; add **Wayfarer → Unlock to Refresh Apps** first; check SideStore; enable the schedule. The new action is a separate step users must add manually after updating/opening Wayfarer; the existing signed shortcut download does not contain it. The guide describes system-enforced local-device authentication, the fact that SideStore still performs refresh, and cancellation/timeout recovery. It does not claim the scheduled lock-screen UI or continuation has passed physical testing.

Local Chrome checks passed at 375 and 1440 pixels and for the offline guide at 375 pixels. Checks cover current release/revision, four refresh steps, the manually inserted unlock action, retained schedule activation, locked-refresh Help, appearance/map guidance and no overflow, page errors or missing local resources. Evidence is under `Wayfarer/build/site-checks/guide16/`. These browser checks do not invoke a native shortcut or test authentication. A separate optional XCTest check found and inserted the Wayfarer action in the simulator’s real Shortcuts app (`Intent6-FinalDiscovery.xcresult`); locked authentication and SideStore execution remain pending.

The user confirmed the locked run reaches the checkpoint before SideStore but not the one after it; the same workflow works unlocked. The Show Alert experiment also failed while locked. Health Check's optional DDI/JIT mount warning is distinguished from the passing core network/VPN/reachability/pairing checks. Recipient one-time schedule activation was established by the later notification checkpoints, while successful scheduled refresh remains unverified. The shared signed shortcut bytes remain unchanged from guide 12.

## Guide 15: map tools and one-time shortcut activation

Guide 15 targets version 0.1.3, build 5. It documents the full-screen waypoint/freehand editor, selecting and dragging pins, Undo/Redo/Clear, Draw/Move map, explicit zoom, optional road following, camera-follow release, compact left/right joystick, mode-capped speed, confirmed-distance system activity progress and Connect VPN handoff to LocalDevVPN. Auto/Light/Dark appearance is retained.

The user's screenshot confirms the signed noon trigger imports with its configured actions, but displays **Automation is turned off**. The required refresh step now tells users to open the blue arrow beside 12:00 PM, enable the schedule, confirm Daily, choose Run Immediately if offered, and check the turned-off banner is gone. The same warning appears beside the download and in Help. This is a documented one-time recipient action; the download does not claim automatic activation. Activation and successful scheduled execution have not been observed. The guide-12 signed shortcut remains byte-identical.

Local Chrome checks passed at 375 and 1440 pixels, plus the offline guide at 375 pixels. They cover build-5 install/source links, guide revision, both starting paths, new map/VPN/joystick instructions, retained dark mode, all refresh steps, the turned-off message/activation path, Help expansion, local resources, JavaScript errors, raw Markdown and horizontal overflow. Screenshots were inspected. Evidence: `Wayfarer/build/site-checks/guide15/`. No native install links, bootstrap commands or shortcuts were executed by these browser checks. App results: 51 standard iOS tests plus the opt-in live-road check; focused pin selection/drag passed separately. New build-5 phone acceptance is pending.

## Guide 14 and route/session controls

Guide 14 explains Set Location versus Plan Route, panel collapse, the persistent session bar, changing route speed within travel-mode caps, ETA in the expanded system activity, saving/reopening/renaming/deleting routes, backups and Auto/Light/Dark appearance. Links and source metadata target version 0.1.2, build 4. The signed noon refresh shortcut is retained from guide 12 without modification. Local browser checks passed at 375 and 1440 pixels, plus the offline guide at 375 pixels: current install target, both starting paths, the new controls/ETA/speed/library instructions, dark mode, retained refresh steps and Help, with no horizontal overflow, JavaScript errors or missing local resources. A mobile screenshot was inspected. Evidence is under `Wayfarer/build/site-checks/guide14/`. On-device Live Activity rendering, speed changes and restoration remain pending.

## Guide 13 and the refreshed interface

Guide 13 points all current install/download links, release notes, the source feed and checksum manifest to version 0.1.1, build 3. It explains the Wayfarer connection header, bookmark, map-style button, integrated travel modes, copying a place, route detail expansion and Settings → Appearance → Theme → Auto/Light/Dark. Existing users are instructed to update the installed app using the same SideStore account. The offline kit includes build 3 and the revised guide. The signed noon-preset shortcut remains byte-identical to guide 12.

Local browser checks passed at 375 and 1440 pixels: build-3 install URL, guide revision, both starting-point tabs, the new interface/dark-mode help, refresh steps, expanded troubleshooting, no horizontal overflow, no JavaScript errors and no local resource failures. The offline guide passed at 375 pixels, including the new UI instructions and existing refresh steps. Screenshots were inspected. Evidence is under `Wayfarer/build/site-checks/guide13/`. The app source passed 33 iOS unit/UI tests; build-3 phone installation and live location acceptance remain pending.

## Current setup and user report

The guide uses a-Shell mini → siboot 2.1.0 → SideStore 0.7.0-alpha → Wayfarer, or an existing working SideStore installation. It installs SideStore directly and explicitly instructs users to tap **Allow** on the Local Discovery permission pop-up.

A user confirmed that **SideStore → Stable → Advanced → 0.7.0-alpha** worked and installed Wayfarer on iOS 27. Nightly's picker did not expose that historical build. Revision 8 makes the successful named-version path the default. The fixed official IPA remains a fallback; its ZIP integrity, app metadata, size and SHA-256 were verified. Its download remains available in Help for both starting paths.

The user then reported an immediate connection error after Start while Device Setup showed “Pairing file ready.” Build 1 mapped all failures at one verification stage to an invalid-pairing message. That report does not establish whether the phone rejected the keys, disconnected, or returned an unexpected response. Build 2 distinguishes those errors, labels local storage “Pairing saved,” and provides re-pairing from interrupted-session recovery. Installation through SideStore does not silently complete Wayfarer's own confirmation in Settings.

## Guide 12 and the iPhone-exported noon preset

The user provided a new `Refresh Apps with VPN.shortcut` exported on the iPhone. The file is published unchanged (22,974 bytes; SHA-256 `4caa01a27fdfd2042af1dc48f1dea1503854cc0409030ca2ba8a08bacc763a58`). Its AEA signature verifies against the included public signing key. Client 5114.0.8.3 retains a `WFTimeOfDayTrigger` whose `WFTimeComponents` are hour 12, minute 0. The five VPN/refresh/notification actions and both VPN-selection import questions are present. VPN parameters contain neutral placeholders, with no private VPN configuration, pairing record or signing key.

The noon trigger contains no explicit recurrence or automation-enablement field. The guide therefore says noon is included, asks users to confirm **Daily** and enable the automation once, and does not claim automatic activation or verified unattended execution. It uses the main Shortcuts **Automation** screen, with a manual creation fallback if a recipient does not receive the imported trigger. The user screenshot establishes that the earlier derivative's actions could be opened on their iPhone; it does not establish a successful refresh or cross-device schedule import.

The current guide, tracked source and release descriptions contain no retired bootstrap-brand references. Obsolete first-preview download packages containing old installation instructions were backed up before retirement; original source history and required license notices are preserved.

## Guide 11 and daily time selection

The user reported that importing the shortcut did not ask for a time. The signed derivative has no automation trigger and only asks for VPN selections; its bytes remain unchanged. The guide now states beside the download that adding the shortcut does not set a daily time. Step 3 gives the explicit iOS 27 path **Shortcuts → Refresh Apps with VPN → Edit → Automation → Time of Day**, followed by Daily, enablement, and **Edit → options → Privacy → Allow Running When Locked**. Help explains the missing prompt. The scheduling path was checked against [Apple's current automation guide](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios). The local macOS signing tool has no supported option to preserve the original newer trigger metadata; the guide does not promise an import-time schedule prompt.

## Guide 10 and the VPN refresh shortcut

Required setup steps remain visible in one path; optional fixes stay under Help. Guide 10 replaces the empty-editor link with an **Add Refresh Shortcut** download. The guide-10 website and offline kit included the signed `Refresh Apps with VPN.shortcut` (22,674 bytes; SHA-256 `25f96fe83b04464736fa23abab8cbdc46ce04ca81854a04639343c868f29949b`).

The derivative uses the user-supplied shortcut's SideStore `RefreshAllIntent` and adds five actions in this order: explicit VPN Connect, Wait 5 seconds, Refresh All Apps, explicit VPN Disconnect, then a success notification. Two import questions bind the Connect and Disconnect actions to the recipient's LocalDevVPN. There is no embedded VPN profile or private pairing/signing material. If the setup questions do not appear, the guide directs users to select LocalDevVPN in both Set VPN actions. A missing VPN selection causes an error rather than an automatic runtime selection prompt. The delay gives the tunnel time to connect but does not verify readiness.

The derivative was signed using `shortcuts sign --mode anyone`. Its AEA signature was verified against the included public signing key; the extracted workflow preserves all five actions and both import questions exactly. The installed macOS signer normalizes the client version to 4711 and removes the original iOS 27 Time of Day trigger. **The guide-10/11 derivative had no included schedule.** The guide asks users to add a daily time once. The original `Refresh All Apps Daily.shortcut` remains unchanged in the user's Downloads (SHA-256 `82f1fd6552ce7cae93b20c261430c45c60f7c04d937bc911cd289d6798a38969`). It is not the guide's download.

The SideStore action retains the supplied account-specific app identifier. The guide asks recipients to replace that action with their installed **SideStore → Refresh All Apps** only if needed, keeping it between Wait and Disconnect. The guide requires Wi-Fi and an idle Wayfarer session because disconnecting the VPN can interrupt an active location session. A refresh failure can stop the shortcut before disconnection; Help explains manual recovery. The guide does not promise zero setup or unattended renewal. Allow Running When Locked does not override the developer connection's recent-unlock requirements.

Static workflow and signature verification do not establish physical iPhone import or execution. VPN selection, cross-account binding, scheduling and successful refresh/disconnection on iOS 27 remain unverified. No shortcut was imported or executed during these checks.

Technical references: [Apple sharing guide](https://support.apple.com/guide/shortcuts/share-shortcuts-apdf01f8c054/ios), [Apple automation guide](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios), [pinned SideStore intent](https://github.com/SideStore/SideStore/blob/6032424a0e56c1c319762e786099bdd9186a238b/AltStore/Intents/App%20Intents/RefreshAllAppsIntent.swift#L103), [bundle identifier construction](https://github.com/SideStore/SideStore/blob/6032424a0e56c1c319762e786099bdd9186a238b/SideStore/Core/Operations/PipelineOperations/FetchProvisioningProfilesOperation.swift#L143), [signed public VPN import-question fixture](https://github.com/JosssphZhou/poki/blob/e76bb234fb63b1cc18f78b2376f5a66e5a7a562a/native/ios-app/scripts/loopback-shortcut.py), [Wait schema](https://github.com/pfgithub/scpl/blob/f3ee66584f71020cf074c1b154f80519b2fabe31/docs/actions/wait.md).

## Browser and package evidence

- Revision 12 passed targeted site and offline checks at 375 pixels: noon preset, Daily/enable confirmation, main-screen Automation navigation, missing-trigger fallback, help expansion and overflow/resource checks. Screenshots were inspected. The published kit12 and checksum match the manifest; HTML/text match sources, the shortcut is byte-identical to the user export, and the IPA is unchanged. Evidence is under `Wayfarer/build/site-checks/guide12/`.

- Revision 11 passed focused checks at 375 and 1440 pixels and offline at 375 pixels: explicit manual time selection, Daily/enablement, Allow Running When Locked, the missing-time-prompt Help entry, guide revision, and overflow/resource checks. The final published kit and checksum match the manifest. Evidence is under `Wayfarer/build/site-checks/guide11/`.

- Revision 10 passed targeted refresh-section checks at 375, 390 and 1440 pixels, plus the offline guide at 375 pixels. All three setup steps, both VPN selections, action replacement order, Wi-Fi/idle guidance and daily schedule setup were checked. No horizontal overflow, JavaScript errors or local resource failures were found; screenshots were inspected. Evidence is under `Wayfarer/build/site-checks/guide10/`.
- The website and offline shortcut links return identical signed bytes. Kit HTML/text match their sources; shortcut and unchanged IPA hashes match the manifest. The published guide-10 kit and its checksum were downloaded and verified. Native import/execution and account actions were not performed.

- Revision 9 passed at 375, 390 and 1440 pixels, plus the offline guide at 375 pixels. Checks cover visible required steps, initially collapsed Help, keyboard tab navigation, both clipboard actions and denied-clipboard selection, same-hash and initial help links, existing-SideStore anchors, local resources and horizontal overflow. Screenshots were inspected under `Wayfarer/build/site-checks/guide9/`.
- The guide-9 kit HTML/text match their sources; its IPA checksum matches the unchanged build-2 IPA. Native installation links, shortcut creation, Apple account actions and bootstrap commands were not executed.

- Revision 8 passed site and offline-guide checks at 375 and 1440 pixels: version selection, Local Discovery permission, first pairing, re-pairing, update-over-existing guidance, exact download/copy targets, local resource loading and horizontal overflow. Screenshots were inspected. Evidence is under `Wayfarer/build/site-checks/guide8/`.
- These are Chrome viewport checks, not physical iPhone Safari tests. No native installation link or bootstrap command was executed during browser testing.
- Earlier guide revisions also covered 390-pixel layout, tabs, keyboard navigation, clipboard-denied fallback, anchors and supported SideStore URL targets.
- The upstream installer and ZIP were downloaded, hash-checked and inspected without execution. The setup command pins both the installer URL and its `SIBOOT_BASE` package source.
- The app's current automated results and package checks are recorded in [VALIDATION.md](../Wayfarer/VALIDATION.md). Public release assets have hashes in `versions.json` and `SHA256SUMS.txt`.

## Outstanding device acceptance

Build-1 installation through SideStore is user-confirmed. A later build-4 iPhone session was observed starting a walking route, showing ETA in the expanded Dynamic Island and returning to the real-location marker after Stop & Restore. Build-5 installation, updated progress rendering, VPN handoff, speed changes, reconnection, background/lock behavior and signing renewal still need physical iOS 27 acceptance. A fresh phone without a Developer Mode toggle is not claimed to work through the phone-only setup; the guide links official computer-assisted setup and repair as fallbacks.

SideStore controls signing and renewal. Refresh both apps before expiry; background refresh is not guaranteed. Automated application and website checks do not establish the outstanding device outcomes.
