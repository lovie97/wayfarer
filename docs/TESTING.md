# Install-page verification

Updated 4 December 2026 for guide revision 9 and Wayfarer 0.1.1 (build 2). The application is a development preview.

## Current setup and user report

The guide uses a-Shell mini → siboot 2.1.0 → SideStore 0.7.0-alpha → Wayfarer, or an existing working SideStore installation. It installs SideStore directly and explicitly instructs users to tap **Allow** on the Local Discovery permission pop-up.

A user confirmed that **SideStore → Stable → Advanced → 0.7.0-alpha** worked and installed Wayfarer on iOS 27. Nightly's picker did not expose that historical build. Revision 8 makes the successful named-version path the default. The fixed official IPA remains a fallback; its ZIP integrity, app metadata, size and SHA-256 were verified. Its download card remains visible in both guide tabs.

The user then reported an immediate connection error after Start while Device Setup showed “Pairing file ready.” Build 1 mapped all failures at one verification stage to an invalid-pairing message. That report does not establish whether the phone rejected the keys, disconnected, or returned an unexpected response. Build 2 distinguishes those errors, labels local storage “Pairing saved,” and provides re-pairing from interrupted-session recovery. Installation through SideStore does not silently complete Wayfarer's own confirmation in Settings.

## Guide 9 and shortcut setup

Required setup steps are visible in one path. The Starting fresh / I have SideStore switch removes irrelevant bootstrap steps; one shared install button follows both paths. Alternate downloads and troubleshooting live in collapsed Help. Direct help links reveal their answer, including the older `#sidestore-download` anchor. The offline kit carries the same simplified instructions and the unchanged build-2 IPA.

The refresh button uses Apple's documented `shortcuts://create-shortcut` route. It opens an empty editor; the user selects their installed SideStore's **Refresh All Apps** action and creates the schedule locally. It is not a preconfigured download and does not automatically install an action or enable automation.

A universal prefilled artifact was not published: the official alpha exposes migrated intent `RefreshAllIntent`, while its default signing appends the user's team to the app bundle identifier. The pinned URL handler has no refresh route and the intent metadata has no bundle aliases. A fixed signed shortcut would therefore target the wrong app for some accounts; automatic rebinding is unverified. No private shortcut library, account credentials or signing identities were used.

The iOS 27 instructions follow [Apple's current automation guide](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios): Edit → Automation → Time of Day, with Allow Running When Locked in shortcut Privacy options. That permission does not override the device-unlock requirements of SideStore's developer connection. The older Automation-tab path remains in Help. Native shortcut creation and a real refresh remain physically unverified.

Technical references: [Apple create-shortcut URL](https://support.apple.com/guide/shortcuts/open-create-and-run-a-shortcut-apda283236d7/ios), [pinned SideStore intent](https://github.com/SideStore/SideStore/blob/6032424a0e56c1c319762e786099bdd9186a238b/AltStore/Intents/App%20Intents/RefreshAllAppsIntent.swift#L103), [bundle identifier construction](https://github.com/SideStore/SideStore/blob/6032424a0e56c1c319762e786099bdd9186a238b/SideStore/Core/Operations/PipelineOperations/FetchProvisioningProfilesOperation.swift#L143), [supported URL routes](https://github.com/SideStore/SideStore/blob/6032424a0e56c1c319762e786099bdd9186a238b/SideStore/DeepLinks/URLHandler.swift#L29).

## Browser and package evidence

- Revision 9 passed at 375, 390 and 1440 pixels, plus the offline guide at 375 pixels. Checks cover visible required steps, initially collapsed Help, keyboard tab navigation, both clipboard actions and denied-clipboard selection, same-hash and initial help links, existing-SideStore anchors, local resources and horizontal overflow. Screenshots were inspected under `Wayfarer/build/site-checks/guide9/`.
- The guide-9 kit HTML/text match their sources; its IPA checksum matches the unchanged build-2 IPA. Native installation links, shortcut creation, Apple account actions and bootstrap commands were not executed.

- Revision 8 passed site and offline-guide checks at 375 and 1440 pixels: version selection, Local Discovery permission, first pairing, re-pairing, update-over-existing guidance, exact download/copy targets, local resource loading and horizontal overflow. Screenshots were inspected. Evidence is under `Wayfarer/build/site-checks/guide8/`.
- These are Chrome viewport checks, not physical iPhone Safari tests. No native installation link or bootstrap command was executed during browser testing.
- Earlier guide revisions also covered 390-pixel layout, tabs, keyboard navigation, clipboard-denied fallback, anchors and supported SideStore URL targets.
- The upstream installer and ZIP were downloaded, hash-checked and inspected without execution. The setup command pins both the installer URL and its `SIBOOT_BASE` package source.
- The app's current automated results and package checks are recorded in [VALIDATION.md](../Wayfarer/VALIDATION.md). Public release assets have hashes in `versions.json` and `SHA256SUMS.txt`.

## Outstanding device acceptance

Build-1 installation through SideStore is user-confirmed. Build-2 update installation, on-device pairing, location updates, Stop & Restore, reconnection, background/lock behavior and renewal remain unverified on physical iOS 27 hardware. A fresh phone without a Developer Mode toggle is not claimed to work through the phone-only setup; the guide links official computer-assisted setup and repair as fallbacks.

SideStore controls signing and renewal. Refresh both apps before expiry; background refresh is not guaranteed. Automated application and website checks do not establish the outstanding device outcomes.
