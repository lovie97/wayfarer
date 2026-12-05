# Installation guide notices

The layout, interactions and bootstrap wrappers are adapted from the user's MIT-licensed [lovie97/toke-n-install](https://github.com/lovie97/toke-n-install) guide. Its copyright and permission notice are preserved in `BOOTSTRAP-LICENSE.txt`. Wayfarer uses its own compass branding, app content and release links.

The default setup command downloads the upstream a-Shell installer from siboot commit `8ef2e212193fe3d20e79e58c0f7a73be93ce2b32`. It sets the installer's supported `SIBOOT_BASE` override to the same commit, pinning the siboot 2.1.0 ZIP download as well. The installer checks the ZIP's embedded SHA-256 before running it. We link to upstream rather than rehosting this installer or its package; hashes are recorded in `versions.json`. See [siboot's a-Shell notices](https://github.com/FrizzleM/siboot/blob/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell/THIRD_PARTY_NOTICES.md) for its MIT and dependency attribution.

For existing Open Minis installations only, `setup.sh` downloads the siboot installer pinned at commit `8e13dd2e13ad888de45bb866d65c200538d106d1` and SideInstaller 2.4.1 from their upstream projects. The installer and IPA are checked against fixed SHA-256 values before execution; the pinned installer also checks the siboot executable. These third-party programs are downloaded from upstream and are not bundled into the Wayfarer app.

`repair.sh` retrieves the unchanged Toke-n `handoff.py` helper from this site's own URL and verifies its fixed checksum. The helper's only key transfer is from the local Minis signing store to the locally installed SideInstaller through an explicit user-approved import. It binds to loopback, uses an unguessable short-lived URL, validates the local account hash and allows one transfer. Its public source contains no real signing key.

Both bootstrap routes remain experimental. See `TESTING.md`. The application has separate historical-source and Rust dependency notices in `Wayfarer/` at the repository root and inside its app bundle.
