# Install-page verification

Updated 4 December 2026 for guide revision 6. The application is a development preview.

## Current setup

The guide uses a-Shell mini → siboot 2.1.0 → SideStore 0.7.0-alpha → Wayfarer, or an existing working SideStore installation. The initial setup installs SideStore directly. The guide explicitly instructs users to tap **Allow** on the Local Discovery permission pop-up.

The official SideStore 0.7.0-alpha resolved sign-in in one user report, after an Apple HTML 503 response in another build. Full Wayfarer installation and renewal have not yet been confirmed on physical hardware.

## Version selection

The guide follows the user's requested **Nightly → Advanced → 0.7.0-alpha** sequence. Read-only inspection of the pinned siboot ZIP and upstream source found that this pin returns no historical versions for Nightly and can display “Nightly always installs the latest build.” The guide directs users seeing that screen to import the fixed 0.7.0-alpha IPA. The Nightly historical-version picker is user-supplied guidance, not independently verified for this pin.

The upstream installer and ZIP were downloaded, hash-checked and inspected without execution. The command pins both the installer URL and its `SIBOOT_BASE` package source. The upstream a-Shell 2.1.0 documentation does not claim a complete end-to-end iPhone acceptance run. The missing-Developer-Mode instructions follow upstream and remain physically unverified here.

## Verification evidence

- The app's validation record covers 28 simulator unit/UI tests, six native-engine tests and six backend tests.
- Release packaging verifies arm64, app identity, languages, license resources, absence of provisioning and configured ingestion services, and IPA checksums.
- Previous browser checks at 375, 390 and 1440 pixels covered layout, tabs, keyboard navigation, clipboard copy, the existing-SideStore shortcut, and supported install/source URL targets. Screenshots were inspected. These are Chrome viewport checks, not physical iPhone Safari tests.
- Guide revision 5 passed targeted 375- and 1440-pixel checks for the permission action, version-selection sequence and direct-IPA fallback. Its offline guide was checked at 375 pixels. No native installation links or setup commands were executed.
- Public release artifacts are listed with SHA-256 hashes in `versions.json` and `SHA256SUMS.txt`.
- Revision 6 passed 375- and 1440-pixel checks after removal of retired setup paths: expanded layout, local links, anchors, copy, tabs, keyboard navigation and all five SideStore URL targets. The offline guide passed at 375 pixels, matched the packaged HTML and retained the same IPA checksum. Screenshots were inspected; the published kit checksum was verified.

## Outstanding device acceptance

Wayfarer installation through SideStore, on-device pairing, location updates, Stop & Restore, reconnection, background/lock behavior and renewal remain unverified on physical iOS 27 hardware. A fresh phone without a Developer Mode toggle is not claimed to work through the phone-only setup. The guide links official computer-assisted setup and repair as fallbacks.

SideStore controls signing and renewal. Refresh both apps before expiry; background refresh is not guaranteed. Automated application and website checks do not establish the outstanding device outcomes.
