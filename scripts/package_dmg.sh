#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT/build/TouchBarStudio.app"
VERSION="2.0.0"
ARCH="$(uname -m)"
DMG_NAME="TouchBarStudio-v${VERSION}-${ARCH}.dmg"
DMG_OUT="$ROOT/build/$DMG_NAME"
STAGE_DIR="$ROOT/build/dmg-stage"

if [[ ! -d "$APP_DIR" ]]; then
    "$ROOT/scripts/build.sh"
fi

rm -rf "$STAGE_DIR" "$DMG_OUT"
mkdir -p "$STAGE_DIR"
cp -R "$APP_DIR" "$STAGE_DIR/"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create \
    -volname "TouchBar Studio" \
    -srcfolder "$STAGE_DIR" \
    -ov \
    -format UDZO \
    "$DMG_OUT" >/dev/null

rm -rf "$STAGE_DIR"
echo "Packaged DMG: $DMG_OUT"
