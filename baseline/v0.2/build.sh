#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build/module-cache build/DockStay.app/Contents/MacOS
swiftc -O -module-cache-path build/module-cache Sources/main.swift -o build/DockStay.app/Contents/MacOS/DockStay -framework AppKit -framework ApplicationServices
cat > build/DockStay.app/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>DockStay</string>
<key>CFBundleIdentifier</key><string>local.stevem.dockstay</string>
<key>CFBundleExecutable</key><string>DockStay</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>0.2</string>
<key>CFBundleShortVersionString</key><string>0.2</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHumanReadableCopyright</key><string>Built for Steve. MIT License.</string>
</dict></plist>
PLIST
codesign --force --sign - --identifier local.stevem.dockstay build/DockStay.app
build/DockStay.app/Contents/MacOS/DockStay --self-test
