#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

mode="${1:---unsigned}"
case "$mode" in
    --unsigned) ;;
    --notarize)
        : "${VERSION:?Set VERSION to the community release version (MAJOR.MINOR.PATCH)}"
        : "${BUILD_NUMBER:?Set the community build number}"
        : "${DEVELOPER_ID_APPLICATION_IDENTITY:?Set the installed Developer ID Application identity}"
        : "${NOTARY_KEYCHAIN_PROFILE:?Set the authorized notarytool keychain profile}"
        ;;
    *) printf '%s\n' "Usage: $0 [--unsigned|--notarize]" >&2; exit 2 ;;
esac
[ "$#" -le 1 ] || { printf '%s\n' "Expected at most one argument." >&2; exit 2; }

dir="$PWD/build/community"
mkdir -p "$dir"
if [ "$mode" = --notarize ]; then
    if ! printf '%s\n' "$VERSION" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'; then
        printf '%s\n' 'VERSION must be a stable MAJOR.MINOR.PATCH release version.' >&2
        exit 2
    fi
    release="$dir/$VERSION"
    mkdir "$release"
    set -- MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD_NUMBER"
else
    set --
fi

xcodebuild -project App/DockStop.xcodeproj -scheme DockStop-Community -configuration Community \
    -destination 'generic/platform=macOS' -derivedDataPath "$dir/DerivedData" \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO "$@" build
app="$dir/DerivedData/Build/Products/Community/DockStop.app"
if [ "$mode" = --unsigned ]; then
    printf '%s\n' "Unsigned build: $app"
    exit 0
fi

ditto "$app" "$release/DockStop.app"
app="$release/DockStop.app"
set --
if [ -n "${DOCKSTOP_APP_GROUP_TEAM_ID:-}" ]; then
    if [ "${#DOCKSTOP_APP_GROUP_TEAM_ID}" -ne 10 ] ||
        ! printf '%s\n' "$DOCKSTOP_APP_GROUP_TEAM_ID" | grep -Eq '^[A-Z0-9]{10}$'; then
        printf '%s\n' 'DOCKSTOP_APP_GROUP_TEAM_ID must be the 10-character Developer ID team ID.' >&2
        exit 2
    fi
    entitlements="$release/AppGroup.entitlements"
    /usr/bin/plutil -create xml1 "$entitlements"
    /usr/bin/plutil -insert 'com\.apple\.security\.application-groups' -xml '<array/>' "$entitlements"
    /usr/bin/plutil -insert 'com\.apple\.security\.application-groups.0' -string \
        "$DOCKSTOP_APP_GROUP_TEAM_ID.app.dockstop.shared" "$entitlements"
    set -- --entitlements "$entitlements"
fi
/usr/bin/codesign --force --sign "$DEVELOPER_ID_APPLICATION_IDENTITY" \
    --identifier app.dockstop.community --options runtime --timestamp "$@" "$app"
/usr/bin/codesign --verify --strict --verbose=2 "$app"

cd "$release"
submittable=submission.zip
trap 'rm -f "$submittable"' EXIT
ditto -c -k --sequesterRsrc --keepParent "$app" "$submittable"
xcrun notarytool submit "$submittable" --keychain-profile "$NOTARY_KEYCHAIN_PROFILE" --wait
xcrun stapler staple "$app"
xcrun stapler validate "$app"
/usr/bin/codesign --verify --strict --verbose=2 "$app"

archive="DockStop-$VERSION-arm64.zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$archive"
shasum -a 256 "$archive" > SHA256SUMS
printf '%s\n' "Community package: $release/$archive (not published)."
