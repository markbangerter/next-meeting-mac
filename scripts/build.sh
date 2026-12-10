#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
plist=Resources/Info.plist
plutil -lint "$plist"
swift test
swift build -c release --arch arm64 --arch x86_64
bin="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/NextMeeting"
dist="${DIST_DIR:-dist}"
app="$dist/Next Meeting.app"
mkdir -p "$app/Contents/MacOS"
install -m 755 "$bin" "$app/Contents/MacOS/NextMeeting"
cp "$plist" "$app/Contents/Info.plist"
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
else
  codesign --force --sign - "$app"
fi
codesign --verify --strict --verbose=2 "$app"
lipo -info "$app/Contents/MacOS/NextMeeting"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  [[ -n "${SIGN_IDENTITY:-}" ]] || { echo "Developer ID signing is required"; exit 1; }
  ditto -c -k --keepParent "$app" "$dist/Next-Meeting-notary.zip"
  xcrun notarytool submit "$dist/Next-Meeting-notary.zip" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$app"
  xcrun stapler validate "$app"
  spctl --assess --type execute --verbose=2 "$app"
  rm "$dist/Next-Meeting-notary.zip"
  ditto -c -k --keepParent "$app" "$dist/Next-Meeting-macOS.zip"
fi
