#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MASTER_PNG="$ROOT/Assets/AppIcon-1024.png"
ICONSET_DIR="$ROOT/Assets/AppIcon.iconset"
OUT_ICNS="$ROOT/Assets/AppIcon.icns"

mkdir -p "$ROOT/Assets"

if [[ "${1:-}" == "--regenerate" ]] || [[ ! -f "$MASTER_PNG" ]]; then
    swift "$ROOT/scripts/generate_icon.swift" "$MASTER_PNG"
fi

rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

declare -a SIZES=(
    "16:icon_16x16.png"
    "32:icon_16x16@2x.png"
    "32:icon_32x32.png"
    "64:icon_32x32@2x.png"
    "128:icon_128x128.png"
    "256:icon_128x128@2x.png"
    "256:icon_256x256.png"
    "512:icon_256x256@2x.png"
    "512:icon_512x512.png"
    "1024:icon_512x512@2x.png"
)

for entry in "${SIZES[@]}"; do
    sz="${entry%%:*}"
    name="${entry##*:}"
    sips -z "$sz" "$sz" "$MASTER_PNG" --out "$ICONSET_DIR/$name" >/dev/null
done

iconutil -c icns "$ICONSET_DIR" -o "$OUT_ICNS"
rm -rf "$ICONSET_DIR"
echo "Generated: $OUT_ICNS"
