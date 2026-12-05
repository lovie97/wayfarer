# Install-page verification

Updated 4 December 2026 for guide revision 8 and Wayfarer 0.1.1 (build 2). The application is a development preview.

## Current setup and user report

The guide uses a-Shell mini → siboot 2.1.0 → SideStore 0.7.0-alpha → Wayfarer, or an existing working SideStore installation. It installs SideStore directly and explicitly instructs users to tap **Allow** on the Local Discovery permission pop-up.

A user confirmed that **SideStore → Stable → Advanced → 0.7.0-alpha** worked and installed Wayfarer on iOS 27. Nightly's picker did not expose that historical build. Revision 8 makes the successful named-version path the default. The fixed official IPA remains a fallback; its ZIP integrity, app metadata, size and SHA-256 were verified. Its download card remains visible in both guide tabs.

The user then reported an immediate connection error after Start while Device Setup showed “Pairing file ready.” Build 1 mapped all failures at one verification stage to an invalid-pairing message. That report does not establish whether the phone rejected the keys, disconnected, or returned an unexpected response. Build 2 distinguishes those errors, labels local storage “Pairing saved,” and provides re-pairing from interrupted-session recovery. Installation through SideStore does not silently complete Wayfarer's own confirmation in Settings.

## Browser and package evidence

- Revision 8 passed site and offline-guide checks at 375 and 1440 pixels: version selection, Local Discovery permission, first pairing, re-pairing, update-over-existing guidance, exact download/copy targets, local resource loading and horizontal overflow. Screenshots were inspected. Evidence is under `Wayfarer/build/site-checks/guide8/`.
- These are Chrome viewport checks, not physical iPhone Safari tests. No native installation link or bootstrap command was executed during browser testing.
- Earlier guide revisions also covered 390-pixel layout, tabs, keyboard navigation, clipboard-denied fallback, anchors and supported SideStore URL targets.
- The upstream installer and ZIP were downloaded, hash-checked and inspected without execution. The setup command pins both the installer URL and its `SIBOOT_BASE` package source.
- The app's current automated results and package checks are recorded in [VALIDATION.md](../Wayfarer/VALIDATION.md). Public release assets have hashes in `versions.json` and `SHA256SUMS.txt`.

## Outstanding device acceptance

Build-1 installation through SideStore is user-confirmed. Build-2 update installation, on-device pairing, location updates, Stop & Restore, reconnection, background/lock behavior and renewal remain unverified on physical iOS 27 hardware. A fresh phone without a Developer Mode toggle is not claimed to work through the phone-only setup; the guide links official computer-assisted setup and repair as fallbacks.

SideStore controls signing and renewal. Refresh both apps before expiry; background refresh is not guaranteed. Automated application and website checks do not establish the outstanding device outcomes.
