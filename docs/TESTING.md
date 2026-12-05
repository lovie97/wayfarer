# Install-page verification

Prepared 4 December 2026. The application is a development preview.

## Reported installation blocker

A user reached SideStore but installation stopped with “You are not signed in.” SideStore Nightly then returned an Apple HTML 503 response during sign-in. The manual configuration recovery sequence did not establish a working login. The user subsequently reported that official SideStore 0.7.0-alpha worked. A new screenshot showed Wayfarer reaching installation verification and failing because all three free-profile app slots were occupied, including SideInstaller. The guide now pins that official release and instructs retiring SideInstaller only after SideStore successfully refreshes itself. Wayfarer installation and renewal have not yet succeeded in the evidence provided.

The installation page now uses SideStore's supported install and source URL schemes. Browser checks at 375, 390 and 1440 pixels verified layout, decoded targets, icon loading and source metadata against the published IPA. Native links were not invoked during automated checks. Importing the source and completing installation still require physical validation.

A custom installer prototype was built locally during investigation but was not published or adopted: the user’s working official SideStore is the preferred route.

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

## Bootstrap correction

The user later reported SideInstaller failing at its initial Apple GrandSlam request with HTTP 503. The guide had pinned SideInstaller 2.1.0; upstream 2.1.1 explicitly fixed that compatibility failure. The corrected existing-Minis route now pins siboot 0.22.1 at `8e13dd2e13ad888de45bb866d65c200538d106d1` and official SideInstaller 2.4.1. Downloads and IPA metadata were verified without executing the installer. Source review confirms `--ipa` forwarding and reuse of the existing Minis signing-key store. Physical recovery remains unverified.

Open Minis has been discontinued according to its maintainer. Fresh phones without it are directed to the current upstream a-Shell bootstrap. The Minis recovery command is only for phones where Minis is already installed; this guide does not claim the new a-Shell route has been tested here.
