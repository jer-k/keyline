#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=".build/Keyline.app"
mkdir -p "$app/Contents/MacOS"
nice -n 15 swiftc -j 1 -swift-version 5 -O Sources/*.swift -o "$app/Contents/MacOS/Keyline"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
<key>CFBundleName</key><string>Keyline</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIdentifier</key><string>local.keyline.practice</string>
<key>CFBundleExecutable</key><string>Keyline</string>
<key>CFBundleShortVersionString</key><string>0.3</string>
<key>CFBundleVersion</key><string>1</string>
<key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $PWD/$app"
