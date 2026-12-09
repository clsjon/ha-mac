#!/bin/bash
# Generate the Xcode project and build the native Mac app. Run on a Mac with Xcode + xcodegen.
#
#   Mac/build.sh                 Debug build, signed (Apple Development, team 5SH484XF4J)
#   CONFIG=Release Mac/build.sh
#   ADHOC=1 Mac/build.sh         unsigned build, then signed ad-hoc: for builds over SSH, where the
#                                login keychain is locked. Runs without the sandbox and app group.
#   INSTALL=1 …                  also copy to ~/Applications and (re)start it
#
# The app lands in Mac/build/Home Assistant Native.app.
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:$PATH"

python3 Tools/generate_shared_sources.py ..
xcodegen generate --quiet

CONFIG="${CONFIG:-Debug}"
# Outside the repo: upstream's SwiftLint build phase lints every Swift file under it, package
# checkouts included.
DERIVED_DATA="${DERIVED_DATA:-$HOME/Library/Developer/Xcode/DerivedData/HomeAssistantMac-native}"
ARGS=(-project HomeAssistantMac.xcodeproj -scheme HomeAssistantMac -configuration "$CONFIG"
      -destination 'platform=macOS' -derivedDataPath "$DERIVED_DATA")
if [ "${ADHOC:-0}" = 1 ]; then
  xcodebuild "${ARGS[@]}" CODE_SIGNING_ALLOWED=NO ${XCB_ARGS:-} build "$@"
else
  xcodebuild "${ARGS[@]}" -allowProvisioningUpdates ${XCB_ARGS:-} build "$@"
fi

APP="build/Home Assistant Native.app"
rm -rf "$APP"
mkdir -p build
cp -R "$DERIVED_DATA/Build/Products/$CONFIG/Home Assistant Native.app" "$APP"
if [ "${ADHOC:-0}" = 1 ]; then
  codesign --force --deep --sign - "$APP"
  echo "built: $PWD/$APP (ad-hoc signed)"
else
  codesign --verify --deep --strict "$APP"
  echo "built: $PWD/$APP"
fi

if [ "${INSTALL:-0}" = 1 ]; then
  osascript -e 'tell application id "com.claes.HomeAssistantMac" to quit' 2>/dev/null || true
  for _ in $(seq 1 20); do pgrep -f "Home Assistant Native.app/Contents/MacOS" >/dev/null || break; sleep 0.5; done
  mkdir -p ~/Applications
  rm -rf ~/Applications/"Home Assistant Native.app"
  cp -R "$APP" ~/Applications/
  open ~/Applications/"Home Assistant Native.app"
  echo "installed: ~/Applications/Home Assistant Native.app"
fi
