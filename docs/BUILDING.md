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

## Community distribution (Developer ID)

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

Before any separately approved publication, review the notes (including known
limitations), download the draft assets together, run `shasum -a 256 -c SHA256SUMS`,
and extract the verified archive with Archive Utility or `ditto -x -k`. Check
`codesign --verify --strict --verbose=2 DockStop.app`,
`xcrun stapler validate DockStop.app`, and
`spctl --assess --type execute --verbose=4 DockStop.app` on a dedicated Mac.
Verify that the displayed Developer ID and Team ID match the authorized team
(`codesign -dv --verbose=4 DockStop.app`). Run the
[physical acceptance checks](ACCEPTANCE-CHECKLIST.md) against that build and
complete the [cask setup](../packaging/homebrew-tap/README.md) for the exact
asset to be shipped. Never turn off Gatekeeper or reset TCC to work around a
failure.
