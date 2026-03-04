#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="ZoomLive Translator"
BUNDLE_DIR="$SCRIPT_DIR/build/${APP_NAME}.app"
CONTENTS_DIR="$BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "==> Building ZoomLiveTranslator..."
cd "$SCRIPT_DIR"
swift build -c release 2>&1

BINARY_PATH=$(swift build -c release --show-bin-path)/ZoomLiveTranslator

echo "==> Creating app bundle..."
rm -rf "$BUNDLE_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BINARY_PATH" "$MACOS_DIR/ZoomLiveTranslator"
cp "$SCRIPT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

if [ -f "$SCRIPT_DIR/Resources/entitlements.plist" ]; then
    codesign --force --sign - --entitlements "$SCRIPT_DIR/Resources/entitlements.plist" "$MACOS_DIR/ZoomLiveTranslator" 2>/dev/null || true
fi

echo ""
echo "==> Build complete!"
echo "    App bundle: $BUNDLE_DIR"
echo ""
echo "    To run:"
echo "    open \"$BUNDLE_DIR\""
echo ""
echo "    First launch will prompt for:"
echo "    1. Screen Recording permission"
echo "    2. Speech Recognition permission"
echo "    Configure in: System Settings > Privacy & Security"
