# DockStop Homebrew tap scaffold

This is the free community edition's tap template, not a live tap. It installs only the signed,
notarized Apple silicon community app for macOS 13 or later (deployment
target, not a runtime compatibility claim). See the
[compatibility matrix](../../docs/COMPATIBILITY-MATRIX.md) for evidence.
Prepare and verify the final ZIP using the [community release checklist](../../docs/BUILDING.md#community-distribution-developer-id);
do not point a cask at a local, unsigned, or draft-only download.

After release approval, a maintainer can copy `Casks/dockstop.rb` into the
`Casks/` directory of `REPLACE_WITH_TAP_OWNER/homebrew-dockstop`. Replace
`REPLACE_WITH_VERSION` with the release version without the leading `v`,
and replace `REPLACE_WITH_OWNER` and `REPLACE_WITH_RELEASE_REPO` with the
actual release repository coordinates. Verify the resulting asset URL
is the downloadable ZIP from that release. Replace `REPLACE_WITH_SHA256`
with the verified SHA-256 of that exact ZIP; check `SHA256SUMS` from the
release and independently hash the downloaded artifact with `shasum -a 256`.
Never use an unchecked or dummy digest.

After filling the placeholders, run `brew style Casks/dockstop.rb` from the
tap and verify install, upgrade, and uninstall on a dedicated Mac:

```sh
brew tap REPLACE_WITH_TAP_OWNER/dockstop
brew install --cask REPLACE_WITH_TAP_OWNER/dockstop/dockstop
brew upgrade --cask REPLACE_WITH_TAP_OWNER/dockstop/dockstop
brew uninstall --cask REPLACE_WITH_TAP_OWNER/dockstop/dockstop
```

The cask copies `DockStop.app` into the Applications directory selected by
Homebrew. With the default `/Applications`, quit and remove the App Store
edition from that directory before installing with Homebrew. Before
installing the App Store edition, quit and uninstall the cask to remove the
community copy from `/Applications`. The edition-specific bundle IDs do not
change the shared filename.

The cask does not change macOS privacy permissions (TCC), disable
Gatekeeper, install login agents, or register a login item. Open DockStop
and grant access to that copy in **System Settings → Privacy & Security →
Accessibility** if you want filtering; login launch is off by default and can
be enabled or disabled in DockStop. Disable it before uninstalling if enabled.
Remove the app's permission entry manually if desired.
