# Build DockStop from source

## Local development (ad-hoc signature)

Use a native macOS shell with Xcode 15 or newer (Swift 5.9 or newer) and its
command-line tools selected. Check `xcode-select -p` and `swift --version`.
The Swift package has no external dependencies. The build script selects the
current shell's architecture and targets macOS 13. For evidence and limits
by OS and architecture, see the [compatibility matrix](COMPATIBILITY-MATRIX.md).

```sh
git clone https://github.com/BandWithUs/dockstop.git
cd dockstop
git checkout --detach <COMMIT_OR_TAG_TO_BUILD>
swift test -c release
scripts/build-dev.sh
file build/DockStopDev.app/Contents/MacOS/DockStop
codesign --verify --strict --verbose=2 build/DockStopDev.app
```

Replace `<COMMIT_OR_TAG_TO_BUILD>` with the reviewed source revision before
running the checkout command. The script runs the debug Swift tests and builds
`build/DockStopDev.app` with the ad-hoc identity `app.dockstop.dev`. These
steps reproduce the build procedure, not byte-for-byte signed artifacts;
record the revision, Xcode/Swift version and architecture for comparison.

No Apple membership, notarization or production keys are needed. To try the app
on a test Mac, run `open build/DockStopDev.app` and use **Settings & Diagnostics**
to identify the copy to grant Accessibility permission manually. Rebuilt or
moved copies can need reauthorization. Do not overwrite or re-sign an existing
DockStay v0.2 or community install. For pure logic only, `swift test` and
`swift test -c release` also work on Linux; they do not build a Mac app.

## Mac App Store

The `DockStop-AppStore` scheme builds the same `App/` sources and
`DockStopCore` as the community scheme, under the proposed
`app.dockstop.mas` identity. It uses only the App Sandbox entitlement, a
generated menu-bar app Info.plist, and the bundled privacy manifest. For a
compile-only check (no signing credentials):

```sh
scripts/package-appstore.sh --unsigned
```

After confirming the App Store Connect reservation and App ID, supply actual
values on the authorized Mac to archive and export a local test candidate.
Clear the [sandbox release gates](appstore-feasibility.md#production-app-release-gates)
before any upload or submission:

```sh
VERSION=REPLACE_WITH_MARKETING_VERSION \
BUILD_NUMBER=REPLACE_WITH_BUILD_NUMBER \
APPLE_TEAM_ID=REPLACE_WITH_TEAM_ID \
MAS_APP_SIGNING_IDENTITY='REPLACE_WITH_APP_DISTRIBUTION_IDENTITY' \
MAS_INSTALLER_SIGNING_IDENTITY='REPLACE_WITH_MAC_INSTALLER_DISTRIBUTION_IDENTITY' \
MAS_PROFILE_SPECIFIER='REPLACE_WITH_MAC_APP_STORE_PROFILE_NAME_OR_UUID' \
scripts/package-appstore.sh --export
```

The archive and local export are under `build/appstore/`. This command does
not upload, submit, or manage App Store Connect records. Inspect the archived
app's signature, entitlements and embedded profile and verify the exported
installer signature with `pkgutil --check-signature` before handing it off.
See the [listing and submission checklist](appstore-listing.md).

### Edition switching and instance locks

Both editions install as `/Applications/DockStop.app` despite having distinct
bundle IDs. Quit DockStop and remove the App Store edition from
`/Applications` before installing through Homebrew. Before installing from the
App Store, quit and uninstall the Homebrew cask so its copy is removed from
`/Applications`. Do not overwrite one edition with the other; grant permission
to the newly installed copy.

By default, the filter lock lives in each edition's Application Support folder
(inside the app container for the App Store edition). Copies of the same edition
share that lock. Across different editions, running-app discovery elects the
earliest launch (PID breaks ties). This detects conflicts and relinquishes the
filter when an earlier copy becomes visible; it is not an atomic lock across
editions during simultaneous startup.

For atomic exclusion across same-team signed builds, set
`DOCKSTOP_APP_GROUP_TEAM_ID` to the actual signing team ID for **both** local
packaging scripts. The optional signed entitlement is
`<TEAM_ID>.app.dockstop.shared`; confirm the same entitlement and accessible
group container on each authorized test build, and ensure the App Store profile
supports the requested entitlement. The unsigned/development builds and the
GitHub draft workflow do not configure an App Group. If any running edition
doesn't have access to the same group, cross-edition conflict detection relies on
running-app discovery.

## Community distribution (Developer ID)

Homebrew distributes the community edition for free. The `DockStop-Community`
scheme uses the same app sources without App Sandbox. To build the unsigned
Apple silicon app locally, use `scripts/package-community.sh --unsigned`.

For a maintainer-approved signed package, install the authorized Developer ID
Application identity and configure an authorized `notarytool` keychain
profile (keep credentials in Keychain, not in the repository). Run:

```sh
VERSION=REPLACE_WITH_RELEASE_VERSION \
BUILD_NUMBER=REPLACE_WITH_BUILD_NUMBER \
DEVELOPER_ID_APPLICATION_IDENTITY='REPLACE_WITH_DEVELOPER_ID_APPLICATION_IDENTITY' \
NOTARY_KEYCHAIN_PROFILE=REPLACE_WITH_NOTARY_KEYCHAIN_PROFILE \
scripts/package-community.sh --notarize
```

The script submits only for notarization, staples and checks the signed app,
and writes the final `DockStop-VERSION-arm64.zip` and `SHA256SUMS` under
`build/community/VERSION/`. It does not create a tag, publish a release, or
push a tap. Continue with the artifact and cask checks below.

### Alternative: GitHub draft workflow

The [release workflow](../.github/workflows/release.yml) is a scaffold for the
maintainer, not permission to ship. It builds Apple silicon from source, stages
`DockStop.app` under the proposed community ID `app.dockstop.community`
already recognized by the app's instance policy, and replaces the ad-hoc
signature with a timestamped **Developer ID Application** signature and
hardened runtime. The development ID stays `app.dockstop.dev`; the planned App
Store ID `app.dockstop.mas` is distinct, and the App Sandbox probe is not a
release build. Confirm production identities before activating the workflow;
an identity change may require coordinated code changes and new permission grants.

Before enabling any signing or notarization, a maintainer must:

1. Protect the default release source branch and configure a GitHub tag
   ruleset for `v*`: allow only trusted maintainers to create release tags;
   prevent updates and deletion. Tag only reviewed commits from the protected
   branch containing the reviewed workflow.
2. Create the `community-release` GitHub environment. Limit its deployment
   refs to protected release tags (selected tags matching `v*`, not branches),
   require a separate reviewer, and disallow self-review and admin bypass.
   Verify these controls are available on the repository's GitHub plan; if
   the protection cannot be enforced, do not add credentials or run releases.
3. Set the following **configuration placeholders** in that environment.
   Use an authorized Apple team with a Developer ID Application certificate
   and private key; never place credentials in the repository, build output,
   or chat.

| Placeholder name | Type | Maintainer supplies |
| --- | --- | --- |
| `DEVELOPER_ID_APPLICATION_IDENTITY` | Variable | Actual Developer ID Application signing identity matching the exported certificate |
| `APPLE_TEAM_ID` | Variable | Actual Apple Developer Team ID for the signing and notarization account |
| `DEVELOPER_ID_CERTIFICATE_BASE64` | Secret | Base64 of the password-protected PKCS#12 export containing the certificate and private key |
| `DEVELOPER_ID_CERTIFICATE_PASSWORD` | Secret | Password of the PKCS#12 export |
| `NOTARY_APPLE_ID` | Secret | Authorized Apple account for notarization |
| `NOTARY_APP_SPECIFIC_PASSWORD` | Secret | App-specific password for that Apple account |

A protected `vMAJOR.MINOR.PATCH` tag push triggers packaging; to run manually,
dispatch the workflow on that tag (the workflow must also exist on the default
branch). A dispatch on a branch does not package anything. Do not create a
release tag or dispatch the workflow as a test of this scaffold: an approved run
submits the signed ZIP to Apple's notarization service.

The workflow uses a temporary signing keychain, waits for notarization and
staples and validates the ticket on the app, then re-zips it as
`DockStop-VERSION-arm64.zip` and hashes that **final** ZIP into `SHA256SUMS`.
A separate job verifies the checksum and creates only a GitHub **draft** with
generated notes. It will fail if a release already exists for the tag; review
or recover that draft manually, rather than rewriting a tag.

### Verify the final community package

Before any separately approved publication, review the notes (including known
limitations), collect the local or draft assets together, run
`shasum -a 256 -c SHA256SUMS`, and extract the verified archive with Archive
Utility or `ditto -x -k`. Check
`codesign --verify --strict --verbose=2 DockStop.app`,
`xcrun stapler validate DockStop.app`, and
`spctl --assess --type execute --verbose=4 DockStop.app` on a dedicated Mac.
Verify that the displayed Developer ID and Team ID match the authorized team
(`codesign -dv --verbose=4 DockStop.app`). Run the
[physical acceptance checks](ACCEPTANCE-CHECKLIST.md) against that build and
complete the [cask setup](../packaging/homebrew-tap/README.md) for the exact
asset to be shipped. Never turn off Gatekeeper or reset TCC to work around a
failure.
