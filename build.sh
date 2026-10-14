#!/bin/bash
# Builds build/QuotaBar.app and a shareable build/QuotaBar.zip
set -euo pipefail
cd "$(dirname "$0")"

# Universal binary: runs on Apple silicon and Intel.
swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/QuotaBar"

APP=build/QuotaBar.app
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/QuotaBar"
cp Resources/Info.plist "$APP/Contents/Info.plist"
xattr -cr "$APP"
codesign --force --sign - "$APP"

# Zip without resource forks / extended attributes (no ._ files for other Macs).
ditto -c -k --norsrc --noextattr --noacl --keepParent "$APP" build/QuotaBar.zip
echo "Done: $APP"

# If QuotaBar is installed in /Applications, update that copy too and restart it if it was running.
INSTALLED=/Applications/QuotaBar.app
if [ -d "$INSTALLED" ]; then
    RUNNING=0
    if pgrep -x QuotaBar >/dev/null; then RUNNING=1; pkill -x QuotaBar; sleep 1; fi
    rm -rf "$INSTALLED"
    ditto "$APP" "$INSTALLED"
    if [ "$RUNNING" = 1 ]; then open "$INSTALLED"; fi
    echo "Updated: $INSTALLED"
fi
