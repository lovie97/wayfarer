# Install-page verification

Prepared 4 December 2026. The application is a development preview.

## Existing evidence

The reference Toke-n guide records an Open Minis/LocalDevVPN bootstrap that reached SideInstaller. A tester then reported SideStore installed after a local signing-key handoff. That guide explicitly says the resulting signing identity and complete installation/renewal sequence were not independently captured. This is supporting evidence for the route, not a Wayfarer installation test.

## Wayfarer checks

- The app's validation record covers 28 simulator unit/UI tests, six Rust tests and six backend tests.
- Release packaging verifies arm64, app identity, languages, license resources, absence of provisioning and configured ingestion services, and IPA checksums.
- Local Chrome checks passed at 375, 390 and 1440 pixels: no horizontal overflow, working tabs and keyboard navigation, step expansion, clipboard copy and selection fallback, the existing-SideStore shortcut, and loaded CSS/JavaScript. Phone and desktop screenshots were inspected. These are browser viewport checks, not physical iPhone Safari tests.
- Shell scripts are syntax-checked. Upstream installer, siboot executable and SideInstaller downloads are hash-checked without execution on this Mac.
- The local handoff helper is copied unchanged from the MIT reference and retains its pinned checksum. No actual Apple Account or signing key is used during website checks.
- The public release artifacts are listed with SHA-256 hashes in `versions.json` and `SHA256SUMS.txt`. Release URLs are verified after publication.

## Outstanding device acceptance

Wayfarer installation through SideStore, on-device pairing, location updates, Stop & Restore, reconnection, background/lock behavior and renewal remain unverified on physical iOS 27 hardware. A fresh phone with no Developer Mode toggle is not claimed to work through the phone-only bootstrap. The guide links the conventional computer-assisted setup as a fallback.

SideStore controls signing and renewal. Refresh both apps before expiry; background refresh is not guaranteed. Success in automated application or website tests does not establish the outstanding device outcomes.
