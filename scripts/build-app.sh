#!/bin/sh
# Builds build/Verse Lock.app. Set SIGN_IDENTITY to sign with a certificate:
# macOS then remembers the app's permissions between builds. VERSION sets the
# app's version, and UNIVERSAL=1 builds for Intel as well as Apple silicon.
set -eu
cd "$(dirname "$0")/.."
app="build/Verse Lock.app"
binary="$app/Contents/MacOS/VerseLock"
mkdir -p "$app/Contents/MacOS"
if [ "${UNIVERSAL:-0}" = 1 ]; then
  for arch in arm64 x86_64; do
    swift build -c release --product VerseLock --triple "$arch-apple-macosx14.0" --scratch-path ".build/$arch"
  done
  lipo -create .build/arm64/release/VerseLock .build/x86_64/release/VerseLock -output "$binary"
else
  swift build -c release --product VerseLock
  cp .build/release/VerseLock "$binary"
fi
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>tw.nath.verse-lock</string>
  <key>CFBundleName</key><string>Verse Lock</string>
  <key>CFBundleExecutable</key><string>VerseLock</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION:-0.0.0}</string>
  <key>CFBundleVersion</key><string>${VERSION:-0.0.0}</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSAppleEventsUsageDescription</key><string>Checks once, at launch, whether Spotify is already playing.</string>
</dict>
</plist>
PLIST
codesign --force --sign "${SIGN_IDENTITY:--}" "$app"
echo "$app"
