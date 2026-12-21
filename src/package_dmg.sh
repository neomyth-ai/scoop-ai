#!/usr/bin/env bash
set -euo pipefail

SCOOP_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="$SCOOP_ROOT/src"
BUILD_OUT="$SCOOP_ROOT/build"
APP_NAME="Scoop.AI"
APP_BUNDLE="$SCOOP_ROOT/${APP_NAME}.app"
DMG_PATH="$BUILD_OUT/${APP_NAME}.dmg"
BUILD_TMP="/tmp/scoop_dmg_stage_$$"
mkdir -p "$BUILD_OUT"

if [ ! -d "$APP_BUNDLE" ]; then
  echo "Error: $APP_BUNDLE not found. Run build.sh first."
  exit 1
fi

rm -rf "$BUILD_TMP"
mkdir -p "$BUILD_TMP/stage/.background"

cp -R "$APP_BUNDLE" "$BUILD_TMP/stage/"
ln -s /Applications "$BUILD_TMP/stage/Applications"

if [ -f "$SRC_DIR/dmg_bg.png" ]; then
  cp "$SRC_DIR/dmg_bg.png" "$BUILD_TMP/stage/.background/bg.png"
fi

echo "==> Creating compressed Universal macOS DMG..."
rm -f "$BUILD_TMP/rw.dmg" "$BUILD_TMP/${APP_NAME}.dmg" "$DMG_PATH"

# Create writable DMG first so we can style Finder icon positions if Finder is available
hdiutil create \
  -volname "${APP_NAME}" \
  -srcfolder "$BUILD_TMP/stage" \
  -ov \
  -format UDRW \
  "$BUILD_TMP/rw.dmg"

MOUNT_DIR="/Volumes/${APP_NAME}"
if [ -d "$MOUNT_DIR" ]; then
  hdiutil detach "$MOUNT_DIR" -force || true
fi

hdiutil attach -readwrite -noverify -noautoopen "$BUILD_TMP/rw.dmg" -mountpoint "$MOUNT_DIR"

# Apply clean Bento Finder window layout (non-fatal if headless)
osascript <<EOF || true
tell application "Finder"
  tell disk "${APP_NAME}"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {260, 180, 920, 600}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 108
    try
      set background picture of viewOptions to file ".background:bg.png"
    end try
    set position of item "${APP_NAME}.app" of container window to {185, 210}
    set position of item "Applications" of container window to {475, 210}
    close
    open
    update without registering applications
    delay 1
    close
  end tell
end tell
EOF

sync
hdiutil detach "$MOUNT_DIR" -force || hdiutil detach "$MOUNT_DIR"

# Convert to final compressed UDZO DMG
hdiutil convert "$BUILD_TMP/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$BUILD_TMP/${APP_NAME}.dmg"
cp "$BUILD_TMP/${APP_NAME}.dmg" "$DMG_PATH"
rm -rf "$BUILD_TMP"

echo "==> DMG ready: $DMG_PATH"
ls -lh "$DMG_PATH"
