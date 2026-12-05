#!/bin/bash
# Builds a universal Sleepless.app and Sleepless.dmg (drag-to-Applications) for sharing.
# Signs with a "Developer ID Application" certificate if one is in your keychain; otherwise ad-hoc.
# To notarize (no Gatekeeper warning at all), also set NOTARY_PROFILE to a `notarytool store-credentials` profile.
set -euo pipefail
cd "$(dirname "$0")"

rm -rf build && mkdir -p build/Sleepless.app/Contents/MacOS build/dmg
for arch in arm64 x86_64; do
  xcrun swiftc -O -target "$arch-apple-macos13.0" Sleepless.swift -o "build/Sleepless-$arch"
done
lipo -create build/Sleepless-arm64 build/Sleepless-x86_64 -output build/Sleepless.app/Contents/MacOS/Sleepless
cp Info.plist build/Sleepless.app/Contents/Info.plist
mkdir -p build/Sleepless.app/Contents/Resources && cp icon/AppIcon.icns build/Sleepless.app/Contents/Resources/

ID="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1)"
if [ -n "$ID" ]; then
  codesign --force --options runtime --timestamp --sign "$ID" build/Sleepless.app
else
  echo "No Developer ID certificate found: signing ad-hoc (users click 'Open Anyway' once)."
  codesign --force --sign - build/Sleepless.app
fi

cp -R build/Sleepless.app build/dmg/
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname Sleepless -srcfolder build/dmg -ov -format UDZO build/Sleepless.dmg

if [ -n "$ID" ] && [ -n "${NOTARY_PROFILE:-}" ]; then
  codesign --sign "$ID" --timestamp build/Sleepless.dmg
  xcrun notarytool submit build/Sleepless.dmg --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple build/Sleepless.dmg
fi
echo "Built build/Sleepless.dmg"
