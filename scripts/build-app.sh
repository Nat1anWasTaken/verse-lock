#!/bin/sh
# Builds build/Verse Lock.app. Set SIGN_IDENTITY to sign with a certificate:
# macOS then remembers the app's permissions between builds.
set -eu
cd "$(dirname "$0")/.."
swift build -c release --product VerseLock
app="build/Verse Lock.app"
mkdir -p "$app/Contents/MacOS"
cp .build/release/VerseLock "$app/Contents/MacOS/VerseLock"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>tw.nath.verse-lock</string>
  <key>CFBundleName</key><string>Verse Lock</string>
  <key>CFBundleExecutable</key><string>VerseLock</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSAppleEventsUsageDescription</key><string>Checks once, at launch, whether Spotify is already playing.</string>
</dict>
</plist>
PLIST
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
echo "$app"
