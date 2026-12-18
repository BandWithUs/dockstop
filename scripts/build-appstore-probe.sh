#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

mode=${1:---timed}
case "$mode" in
    --timed|--manual|--control) ;;
    *) echo "Usage: $0 [--timed|--manual|--control]" >&2; exit 2 ;;
esac

if [ "$(uname -s)" != Darwin ]; then
    echo 'The App Store probe requires macOS, Xcode and a logged-in desktop.' >&2
    exit 1
fi
if pgrep -x DockStopProbe >/dev/null; then
    echo 'Quit the running DockStop Probe before building or launching another copy.' >&2
    exit 1
fi

mkdir -p build/appstore-probe
run_dir="$(mktemp -d "$PWD/build/appstore-probe/run.XXXXXX")"
echo "Logs: $run_dir"
{
    sw_vers
    uname -a
    xcodebuild -version
} > "$run_dir/environment.log"
cat "$run_dir/environment.log"

bundle_id=app.dockstop.appstore-probe
set -- CODE_SIGNING_ALLOWED=NO
if [ "$mode" = --control ]; then
    bundle_id=app.dockstop.appstore-probe-control
    set -- "$@" ENABLE_APP_SANDBOX=NO
fi

if ! xcodebuild -project AppStoreProbe/DockStopProbe.xcodeproj -scheme DockStopProbe \
    -configuration Release -derivedDataPath "$run_dir" \
    PRODUCT_BUNDLE_IDENTIFIER="$bundle_id" "$@" build > "$run_dir/build.log" 2>&1; then
    tail -60 "$run_dir/build.log" >&2
    exit 1
fi
app="$run_dir/Build/Products/Release/DockStopProbe.app"
set -- --force --sign - --identifier "$bundle_id"
if [ "$mode" != --control ]; then
    set -- "$@" --entitlements AppStoreProbe/DockStopProbe.entitlements
fi
codesign "$@" "$app"
codesign --verify --strict --verbose=2 "$app"
codesign -d --entitlements - "$app" > "$run_dir/entitlements.log" 2>&1
cat "$run_dir/entitlements.log"

if [ "$mode" = --manual ]; then
    echo 'Use the DockStop Probe menu; quit the probe when finished.'
    set --
else
    echo 'Move the pointer with the probe menu closed during the 20-second window.'
    set -- --args --timed
fi
start="$(date '+%Y-%m-%d %H:%M:%S')"
result=0
open -W --stdout "$run_dir/probe.log" --stderr "$run_dir/probe-stderr.log" "$app" "$@" || result=$?
for file in probe.log probe-stderr.log; do
    if [ -f "$run_dir/$file" ]; then
        printf '\n--- %s ---\n' "$file"
        cat "$run_dir/$file"
    fi
done

printf '\n--- sandbox.log ---\n'
/usr/bin/log show --start "$start" --style compact --info \
    --predicate '(subsystem == "com.apple.sandbox" OR process == "sandboxd" OR sender == "Sandbox") AND eventMessage CONTAINS[c] "DockStopProbe"' \
    > "$run_dir/sandbox.log" 2>&1 || echo 'Could not read unified logs; see sandbox.log.' >&2
cat "$run_dir/sandbox.log"
echo "Logs: $run_dir"
[ "$result" -eq 0 ] || exit "$result"
if [ ! -s "$run_dir/probe.log" ]; then
    echo 'Probe produced no diagnostics; check the launch and stderr logs.' >&2
    exit 1
fi
if [ "$mode" != --manual ] && ! grep -Fqx '[end of timed window]' "$run_dir/probe.log"; then
    echo 'Probe exited before the 20-second window completed; diagnostics are incomplete.' >&2
    exit 1
fi
