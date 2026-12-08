#!/usr/bin/env bash
set -euo pipefail

# Downloads the universal (arm64 + x86_64) sherpa-onnx v1.13.8 runtime and
# Kokoro-82M int8 neural voice model (Female: Bella, Male: Michael) into src/tts/
# so Scoop.ai builds with 100% offline, realistic human voices built in.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TTS_DIR="$SCRIPT_DIR/tts"
TMP_DIR="/tmp/scoop_tts_fetch_$$"

rm -rf "$TMP_DIR" "$TTS_DIR"
mkdir -p "$TMP_DIR" "$TTS_DIR/bin" "$TTS_DIR/lib"

echo "==> Downloading sherpa-onnx v1.13.8 universal macOS runtime..."
curl -fL --retry 2 \
  "https://github.com/k2-fsa/sherpa-onnx/releases/download/v1.13.8/sherpa-onnx-v1.13.8-osx-universal2-shared.tar.bz2" \
  -o "$TMP_DIR/runtime.tar.bz2"
tar -xjf "$TMP_DIR/runtime.tar.bz2" -C "$TMP_DIR"
RT_ROOT="$(find "$TMP_DIR" -maxdepth 1 -type d -name 'sherpa-onnx-*' | head -n 1)"
cp "$RT_ROOT/bin/sherpa-onnx-offline-tts" "$TTS_DIR/bin/"
cp -a "$RT_ROOT/lib/"*onnxruntime*.dylib "$TTS_DIR/lib/"
chmod +x "$TTS_DIR/bin/sherpa-onnx-offline-tts"

echo "==> Downloading Kokoro-82M int8 neural human voice model..."
curl -fL --retry 2 \
  "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/kokoro-int8-en-v0_19.tar.bz2" \
  -o "$TMP_DIR/kokoro.tar.bz2"
tar -xjf "$TMP_DIR/kokoro.tar.bz2" -C "$TTS_DIR"

rm -rf "$TMP_DIR"
echo "==> Done! On-device neural TTS ready at: $TTS_DIR"
