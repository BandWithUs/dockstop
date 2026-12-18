#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

mode="${1:---unsigned}"
case "$mode" in
    --unsigned) ;;
    --export)
        : "${VERSION:?Set the App Store marketing version}"
        : "${BUILD_NUMBER:?Set the App Store build number}"
        : "${APPLE_TEAM_ID:?Set the authorized Apple Developer Team ID}"
        : "${MAS_APP_SIGNING_IDENTITY:?Set the Mac App Distribution or Apple Distribution identity}"
        : "${MAS_INSTALLER_SIGNING_IDENTITY:?Set the Mac Installer Distribution identity}"
        : "${MAS_PROFILE_SPECIFIER:?Set the Mac App Store provisioning profile name or UUID}"
        ;;
    *) printf '%s\n' "Usage: $0 [--unsigned|--export]" >&2; exit 2 ;;
esac
[ "$#" -le 1 ] || { printf '%s\n' "Expected at most one argument." >&2; exit 2; }

dir="$PWD/build/appstore"
project="App/DockStop.xcodeproj"
archive="$dir/DockStop.xcarchive"
mkdir -p "$dir"

if [ "$mode" = --unsigned ]; then
    xcodebuild -project "$project" -scheme DockStop-AppStore -configuration AppStore \
        -destination 'generic/platform=macOS' -derivedDataPath "$dir/DerivedData" \
        CODE_SIGNING_ALLOWED=NO build
    printf '%s\n' "Unsigned build: $dir/DerivedData/Build/Products/AppStore/DockStop.app"
    exit 0
fi

if [ -e "$archive" ] || [ -e "$dir/export" ]; then
    printf '%s\n' "Move the existing archive/export out of $dir before building another package." >&2
    exit 1
fi

# Xcode and codesign must create readable resources for the installer payload.
umask 022
set --
if [ -n "${DOCKSTOP_APP_GROUP_TEAM_ID:-}" ]; then
    if [ "$DOCKSTOP_APP_GROUP_TEAM_ID" != "$APPLE_TEAM_ID" ]; then
        printf '%s\n' 'DOCKSTOP_APP_GROUP_TEAM_ID must match APPLE_TEAM_ID.' >&2
        exit 2
    fi
    set -- CODE_SIGN_ENTITLEMENTS=DockStopAppStoreGroup.entitlements \
        DOCKSTOP_APP_GROUP_TEAM_ID="$DOCKSTOP_APP_GROUP_TEAM_ID"
fi

xcodebuild -project "$project" -scheme DockStop-AppStore -configuration AppStore \
    -destination 'generic/platform=macOS' -derivedDataPath "$dir/DerivedData" \
    -archivePath "$archive" DEVELOPMENT_TEAM="$APPLE_TEAM_ID" \
    CODE_SIGN_IDENTITY="$MAS_APP_SIGNING_IDENTITY" PROVISIONING_PROFILE_SPECIFIER="$MAS_PROFILE_SPECIFIER" \
    MARKETING_VERSION="$VERSION" CURRENT_PROJECT_VERSION="$BUILD_NUMBER" "$@" archive

app="$archive/Products/Applications/DockStop.app"
unreadable="$(find "$app" -type f ! -perm -0444 -print)"
if [ -n "$unreadable" ]; then
    printf 'App Store payload contains files that are not world-readable:\n%s\n' "$unreadable" >&2
    exit 1
fi

options="$dir/ExportOptions.plist"
/usr/bin/plutil -create xml1 "$options"
/usr/bin/plutil -insert method -string app-store-connect "$options"
/usr/bin/plutil -insert destination -string export "$options"
/usr/bin/plutil -insert teamID -string "$APPLE_TEAM_ID" "$options"
/usr/bin/plutil -insert signingStyle -string manual "$options"
/usr/bin/plutil -insert signingCertificate -string "$MAS_APP_SIGNING_IDENTITY" "$options"
/usr/bin/plutil -insert installerSigningCertificate -string "$MAS_INSTALLER_SIGNING_IDENTITY" "$options"
/usr/bin/plutil -insert manageAppVersionAndBuildNumber -bool NO "$options"
/usr/bin/plutil -insert provisioningProfiles -xml '<dict/>' "$options"
/usr/bin/plutil -insert 'provisioningProfiles.app\.dockstop\.mas' -string "$MAS_PROFILE_SPECIFIER" "$options"

xcodebuild -exportArchive -archivePath "$archive" -exportPath "$dir/export" -exportOptionsPlist "$options"
printf '%s\n' "Local App Store export: $dir/export (not uploaded)."
