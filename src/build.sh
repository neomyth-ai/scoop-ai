#!/usr/bin/env bash
set -euo pipefail

SCOOP_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="$SCOOP_ROOT/src"
BUILD_TMP="/tmp/scoop_ai_build_$$"
APP_NAME="Scoop.AI"
APP_BUNDLE="$SCOOP_ROOT/${APP_NAME}.app"
DMG_PATH="$SCOOP_ROOT/build/${APP_NAME}.dmg"

echo "==> Building ${APP_NAME} (Universal macOS arm64 + x86_64)"
rm -rf "$BUILD_TMP"
mkdir -p "$BUILD_TMP/icon.iconset"

# 1. Generate 1024x1024 Dark & Light App Icons using the new 3D glossy 'S' logo
echo "==> Generating Dark & Light Scoop.ai App Icons & .icns..."
export TMPDIR="/tmp"
LOGO_S="$SRC_DIR/assets/logo_s.png"
swift "$SRC_DIR/generate_icon.swift" "$LOGO_S" "$BUILD_TMP/AppIconDark.png" dark
swift "$SRC_DIR/generate_icon.swift" "$LOGO_S" "$BUILD_TMP/AppIconLight.png" light
cp "$BUILD_TMP/AppIconDark.png" "$BUILD_TMP/AppIcon1024.png"

for sz in 16 32 64 128 256 512 1024; do
  sips -z $sz $sz "$BUILD_TMP/AppIcon1024.png" --out "$BUILD_TMP/icon_${sz}.png" >/dev/null
done

python3 - "$BUILD_TMP" "$BUILD_TMP/AppIcon.icns" <<'PY'
import os, struct, sys

tmp_dir, out_icns = sys.argv[1], sys.argv[2]
# Standard Apple PNG-in-ICNS OSType chunk codes
chunks = [
    (b"icp4", "icon_16.png"),
    (b"icp5", "icon_32.png"),
    (b"ic11", "icon_32.png"),   # 16x16@2x
    (b"icp6", "icon_64.png"),
    (b"ic12", "icon_64.png"),   # 32x32@2x
    (b"ic07", "icon_128.png"),
    (b"ic13", "icon_256.png"),  # 128x128@2x
    (b"ic08", "icon_256.png"),
    (b"ic14", "icon_512.png"),  # 256x256@2x
    (b"ic09", "icon_512.png"),
    (b"ic10", "icon_1024.png"), # 512x512@2x
]
body = bytearray()
for code, fname in chunks:
    with open(os.path.join(tmp_dir, fname), "rb") as f:
        data = f.read()
    body += code + struct.pack(">I", len(data) + 8) + data

with open(out_icns, "wb") as f:
    f.write(b"icns" + struct.pack(">I", len(body) + 8) + body)
print(f"Packed {out_icns} ({len(body) + 8} bytes)")
PY
file "$BUILD_TMP/AppIcon.icns"

# 2. Compile Universal Swift Binary (arm64 + x86_64, macOS 13.0+)
SWIFT_FILES=(
  "$SRC_DIR/swift/Models.swift"
  "$SRC_DIR/swift/XMLFeedParser.swift"
  "$SRC_DIR/swift/FeedEngine.swift"
  "$SRC_DIR/swift/YouTubeEngine.swift"
  "$SRC_DIR/swift/ReaderEngine.swift"
  "$SRC_DIR/swift/GoogleCloudSync.swift"
  "$SRC_DIR/swift/SupabaseSync.swift"
  "$SRC_DIR/swift/AutoUpdater.swift"
  "$SRC_DIR/swift/PowerTools.swift"
  "$SRC_DIR/swift/AppDelegate.swift"
  "$SRC_DIR/swift/main.swift"
)

SDK_PATH="$(xcrun --show-sdk-path)"

echo "==> Compiling arm64 slice..."
swiftc -O \
  -target arm64-apple-macos13.0 \
  -sdk "$SDK_PATH" \
  -framework AppKit -framework WebKit -framework Foundation -framework CryptoKit -framework Network -framework Security -framework UniformTypeIdentifiers -framework AVFoundation -framework UserNotifications \
  "${SWIFT_FILES[@]}" \
  -o "$BUILD_TMP/ScoopAI_arm64"

echo "==> Compiling x86_64 slice..."
swiftc -O \
  -target x86_64-apple-macos13.0 \
  -sdk "$SDK_PATH" \
  -framework AppKit -framework WebKit -framework Foundation -framework CryptoKit -framework Network -framework Security -framework UniformTypeIdentifiers -framework AVFoundation -framework UserNotifications \
  "${SWIFT_FILES[@]}" \
  -o "$BUILD_TMP/ScoopAI_x86_64"

echo "==> Creating Universal Binary with lipo..."
lipo -create "$BUILD_TMP/ScoopAI_arm64" "$BUILD_TMP/ScoopAI_x86_64" -output "$BUILD_TMP/ScoopAI"
file "$BUILD_TMP/ScoopAI"

# 3. Assemble Scoop.AI.app Bundle
echo "==> Assembling ${APP_BUNDLE}..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources/web"

cp "$BUILD_TMP/ScoopAI" "$APP_BUNDLE/Contents/MacOS/ScoopAI"
chmod +x "$APP_BUNDLE/Contents/MacOS/ScoopAI"
cp "$SRC_DIR/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
cp "$BUILD_TMP/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
cp "$BUILD_TMP/AppIconDark.png" "$APP_BUNDLE/Contents/Resources/AppIconDark.png"
cp "$BUILD_TMP/AppIconLight.png" "$APP_BUNDLE/Contents/Resources/AppIconLight.png"
cp -R "$SRC_DIR/web/"* "$APP_BUNDLE/Contents/Resources/web/"
if [ -d "$SRC_DIR/tts" ]; then
  echo "==> Bundling on-device Kokoro-82M neural human voice engine (Male & Female)..."
  cp -R "$SRC_DIR/tts" "$APP_BUNDLE/Contents/Resources/tts"
  chmod +x "$APP_BUNDLE/Contents/Resources/tts/bin/sherpa-onnx-offline-tts"
  # Embed relative @loader_path/../lib rpath so libonnxruntime.dylib always loads natively inside .app!
  install_name_tool -add_rpath "@loader_path/../lib" "$APP_BUNDLE/Contents/Resources/tts/bin/sherpa-onnx-offline-tts" 2>/dev/null || true
fi
printf "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

# 4. Ad-hoc Sign for Clean Launch on Apple Silicon & Intel Macs
echo "==> Code-signing ${APP_NAME}.app..."
if [ -d "$APP_BUNDLE/Contents/Resources/tts" ]; then
  codesign --force --sign - "$APP_BUNDLE/Contents/Resources/tts/lib/libonnxruntime.dylib"
  codesign --force --sign - "$APP_BUNDLE/Contents/Resources/tts/bin/sherpa-onnx-offline-tts"
fi
codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

# 5. Generate DMG background & save icon preview
swift "$SRC_DIR/generate_dmg_bg.swift" "$SRC_DIR/dmg_bg.png"
cp "$BUILD_TMP/AppIcon1024.png" "$SRC_DIR/AppIconPreview.png"
rm -rf "$BUILD_TMP"

if [ "${1:-}" = "--app-only" ]; then
  echo "==> App bundle built & signed: $APP_BUNDLE"
  exit 0
fi

# 6. Package Polished Installable DMG
bash "$SRC_DIR/package_dmg.sh"
