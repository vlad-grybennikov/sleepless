#!/bin/bash
# Builds Sleepless from source, installs it to /Applications, and allows it to run
# exactly two commands as root: `pmset -a disablesleep 0` and `pmset -a disablesleep 1`.
set -euo pipefail
cd "$(dirname "$0")"

if [ "$(id -u)" -eq 0 ]; then echo "Run ./install.sh as yourself, not with sudo."; exit 1; fi
USER_NAME="$(id -un)"
APP="/Applications/Sleepless.app"

if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Swift compiler not found. Installing Apple Command Line Tools: rerun ./install.sh when that finishes."
  xcode-select --install || true
  exit 1
fi

echo "==> Building"
rm -rf build && mkdir -p build/Sleepless.app/Contents/MacOS
xcrun swiftc -O -target "$(uname -m)-apple-macos13.0" Sleepless.swift -o build/Sleepless.app/Contents/MacOS/Sleepless
cp Info.plist build/Sleepless.app/Contents/Info.plist
mkdir -p build/Sleepless.app/Contents/Resources && cp icon/AppIcon.icns build/Sleepless.app/Contents/Resources/
codesign --force --sign - build/Sleepless.app >/dev/null

echo "==> Allowing $USER_NAME to toggle 'disablesleep' (macOS asks for your password once)"
RULE="$(mktemp)"
cat > "$RULE" <<RULE_EOF
# Sleepless: lets $USER_NAME turn lid-closed sleep on/off. These two exact commands only.
$USER_NAME ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
RULE_EOF
sudo /usr/sbin/visudo -cf "$RULE" >/dev/null
sudo install -m 0440 -o root -g wheel "$RULE" /etc/sudoers.d/sleepless
rm -f "$RULE"

echo "==> Installing to $APP"
pkill -x Sleepless 2>/dev/null && sleep 1 || true
rm -rf "$APP"
cp -R build/Sleepless.app "$APP"
rm -rf build
open "$APP"

echo "Done. Click the cup icon in the menu bar → 'Stay Awake with Lid Closed'."
