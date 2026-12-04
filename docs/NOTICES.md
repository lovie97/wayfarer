# Installation guide notices

The layout, interactions and bootstrap wrappers are adapted from the user's MIT-licensed [lovie97/toke-n-install](https://github.com/lovie97/toke-n-install) guide. Its copyright and permission notice are preserved in `BOOTSTRAP-LICENSE.txt`. Wayfarer uses its own compass branding, app content and release links.

`setup.sh` downloads the siboot installer pinned at commit `92e049ffdbe32cc9d67298ea141c85c68fb7bb95` and SideInstaller 2.1.0 from their upstream projects. The installer and IPA are checked against fixed SHA-256 values before execution; the pinned installer also checks the siboot executable. These third-party programs are downloaded from upstream and are not bundled into the Wayfarer app.

`repair.sh` retrieves the unchanged Toke-n `handoff.py` helper from this site's own URL and verifies its fixed checksum. The helper's only key transfer is from the local Minis signing store to the locally installed SideInstaller through an explicit user-approved import. It binds to loopback, uses an unguessable short-lived URL, validates the local account hash and allows one transfer. Its public source contains no real signing key.

This bootstrap route remains experimental. See `TESTING.md`. The application has separate historical-source and Rust dependency notices in `Wayfarer/` at the repository root and inside its app bundle.
