#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

if [ "$(uname -s)" != Darwin ]; then
    echo 'The development app requires macOS and the Xcode command-line tools.' >&2
    exit 1
fi

swift test

target="$(uname -m)-apple-macosx13.0"
bundle_id=invalid.placeholder.dockstay.dev
app=build/DockStayDev.app
core=build/dev-core
mkdir -p "$app/Contents/MacOS" "$core"
xcrun swiftc -target "$target" -O -parse-as-library -emit-library -static -emit-module -module-name DockStayCore \
    -emit-module-path "$core/DockStayCore.swiftmodule" Sources/DockStayCore/DisplayFilter.swift \
    -o "$core/libDockStayCore.a"
xcrun swiftc -target "$target" -O -I "$core" -L "$core" -lDockStayCore App/main.swift \
    -o "$app/Contents/MacOS/DockStay" -framework AppKit -framework ApplicationServices
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>DockStay Dev</string>
<key>CFBundleDisplayName</key><string>DockStay Dev</string>
<key>CFBundleIdentifier</key><string>$bundle_id</string>
<key>CFBundleExecutable</key><string>DockStay</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>0.2</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
PLIST
codesign --force --sign - --identifier "$bundle_id" "$app"
printf '%s\n' "Built $app (ad-hoc signed, placeholder development identity)."
