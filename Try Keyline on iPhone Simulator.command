#!/bin/bash
# Run a single simulated iPhone. Leave existing simulator sessions alone.
set -euo pipefail
cd "$(dirname "$0")"
if [[ -d /Applications/Xcode.app/Contents/Developer ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
else
    export DEVELOPER_DIR="$(xcode-select -p)"
fi
app=".build/iphonesim/Build/Products/Debug-iphonesimulator/Keyline.app"
phone="$(xcrun simctl list devices available -j | python3 -c '
import json,sys
phones = [d for devices in json.load(sys.stdin)["devices"].values()
          for d in devices if d["name"].startswith("iPhone")]
if phones:
    print(min(phones, key=lambda p:(p["state"]!="Booted",p["name"]!="iPhone 17 Pro"))["udid"])
')"
if [[ -z "$phone" ]]; then
    echo "Choose iOS in Xcode Settings > Components, then try again."
    exit 1
fi
if [[ "$*" == "--check" ]]; then
    test -x "$app/Keyline"
    codesign --verify "$app"
    echo "Simulator and Keyline build found."
    exit 0
fi
if [[ "$(sysctl -n kern.memorystatus_vm_pressure_level)" != "1" ]]; then
    echo "Memory pressure is elevated. Use Play Keyline.command for the lightweight Mac version."
    exit 1
fi
if [[ ! -x "$app/Keyline" ]] || [[ -n "$(find Sources Assets.xcassets Keyline.xcodeproj/project.pbxproj -type f -newer "$app/Keyline" -print -quit)" ]]; then
    echo "Building Keyline for iPhone Simulator…"
    mkdir -p .build
    nice -n 15 xcodebuild -quiet -jobs 1 -project Keyline.xcodeproj -scheme Keyline \
        -configuration Debug -destination 'generic/platform=iOS Simulator' \
        -derivedDataPath "$PWD/.build/iphonesim" ARCHS="$(uname -m)" ONLY_ACTIVE_ARCH=YES build
fi
if ! xcrun simctl list devices booted | grep -Fq "$phone"; then
    echo "Starting one iPhone. The first launch may take a minute."
    xcrun simctl boot "$phone"
    trap 'xcrun simctl shutdown "$phone" >/dev/null 2>&1 || true' EXIT
fi
open "$DEVELOPER_DIR/Applications/Simulator.app" --args -CurrentDeviceUDID "$phone"
xcrun simctl bootstatus "$phone" >/dev/null
xcrun simctl install "$phone" "$app"
xcrun simctl launch --terminate-running-process "$phone" com.jeremykreutzbender.keyline
echo "Open Foundations and choose Middle C and the staff. Use Command + Left or Right Arrow to rotate."
if [[ -n "$(trap -p EXIT)" ]]; then
    read -r -p "Press Return here when finished to shut down this simulator. " || true
fi
