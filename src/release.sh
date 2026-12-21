#!/usr/bin/env bash
set -euo pipefail

# Builds Universal Scoop.AI.app, packages BOTH Scoop.AI.dmg (fresh install) AND
# Scoop.AI.app.zip (1-click in-app auto-update archive), and optionally publishes
# a GitHub Release to https://github.com/neomyth-ai/scoop-ai
#
# Usage:
#   ./src/release.sh                 # Build DMG + Auto-Update ZIP locally
#   ./src/release.sh v2.3.0 --push   # Build + publish GitHub Release via gh CLI

SCOOP_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="$SCOOP_ROOT/src"
BUILD_OUT="$SCOOP_ROOT/build"
VERSION="${1:-}"
DO_PUSH="${2:-}"
mkdir -p "$BUILD_OUT"

if [ ! -d "$SRC_DIR/tts/kokoro-int8-en-v0_19" ]; then
  echo "==> Kokoro-82M TTS assets not found; running download_tts.sh..."
  bash "$SRC_DIR/download_tts.sh"
fi

echo "==> 1. Compiling & signing universal Scoop.AI.app..."
bash "$SRC_DIR/build.sh" --app-only

echo "==> 2. Packaging build/Scoop.AI.dmg..."
bash "$SRC_DIR/package_dmg.sh"

echo "==> 3. Packaging build/Scoop.AI.app.zip for In-App Auto-Updater..."
rm -f "$BUILD_OUT/Scoop.AI.app.zip"
ditto -c -k --sequesterRsrc --keepParent "$SCOOP_ROOT/Scoop.AI.app" "$BUILD_OUT/Scoop.AI.app.zip"

ls -lh "$BUILD_OUT/Scoop.AI.dmg" "$BUILD_OUT/Scoop.AI.app.zip"

if [ "$DO_PUSH" = "--push" ] && [ -n "$VERSION" ]; then
  if ! command -v gh >/dev/null 2>&1; then
    echo "Error: gh CLI not installed. Install with: brew install gh"
    exit 1
  fi
  echo "==> 4. Publishing GitHub Release $VERSION to neomyth-ai/scoop-ai..."
  gh release create "$VERSION" \
    "$BUILD_OUT/Scoop.AI.dmg" \
    "$BUILD_OUT/Scoop.AI.app.zip" \
    --repo "neomyth-ai/scoop-ai" \
    --title "Scoop.ai $VERSION" \
    --generate-notes
  echo "==> Release $VERSION live! Existing Scoop.ai users will receive the in-app update prompt automatically."
fi
