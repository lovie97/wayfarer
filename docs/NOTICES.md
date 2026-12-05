# Installation guide notices

The installation site's MIT copyright and permission notice is preserved in [BOOTSTRAP-LICENSE.txt](BOOTSTRAP-LICENSE.txt). Wayfarer uses its own compass branding, app content and release links.

The setup command downloads the upstream a-Shell installer from siboot commit `8ef2e212193fe3d20e79e58c0f7a73be93ce2b32`. It sets the installer's supported `SIBOOT_BASE` override to the same commit, pinning the siboot 2.1.0 ZIP download as well. The installer checks the ZIP's embedded SHA-256 before running it. The installer and package are downloaded from upstream; hashes are recorded in `versions.json`. See [siboot's a-Shell notices](https://github.com/FrizzleM/siboot/blob/8ef2e212193fe3d20e79e58c0f7a73be93ce2b32/ashell/THIRD_PARTY_NOTICES.md) for its MIT and dependency attribution.

The setup route remains experimental. See `TESTING.md`. The application's copyright and dependency notices are retained in its source and app bundle.
