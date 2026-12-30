#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT/build/TouchBarStudio.app"
BIN="$APP_DIR/Contents/MacOS/TouchBarStudio"
RES_DIR="$APP_DIR/Contents/Resources"
ICNS="$ROOT/Assets/AppIcon.icns"

VERSION="2.0.0"
BUILD_NUM="200"

if [[ ! -f "$ICNS" ]]; then
    echo "AppIcon.icns not found, generating from vector script..."
    "$ROOT/scripts/make_icns.sh" --regenerate
fi

rm -rf "$APP_DIR" "$ROOT/build/TouchStatusBar.app"
mkdir -p "$APP_DIR/Contents/MacOS" "$RES_DIR"

cp "$ICNS" "$RES_DIR/AppIcon.icns"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>TouchBarStudio</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.serein.touchbarstudio</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>TouchBar Studio</string>
    <key>CFBundleDisplayName</key>
    <string>TouchBar Studio</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUM}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 TouchBar Studio Contributors. MIT License.</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>TouchBar Studio needs Apple Events access to read Now Playing track info or toggle macOS Dark Mode from the Touch Bar.</string>
</dict>
</plist>
PLIST

echo "Compiling TouchBar Studio v${VERSION}..."
swiftc -O \
    -import-objc-header "$ROOT/Sources/TouchBarPrivate.h" \
    "$ROOT/Sources/NativeBridges.swift" \
    "$ROOT/Sources/LayoutConfig.swift" \
    "$ROOT/Sources/MediaController.swift" \
    "$ROOT/Sources/TouchBarCanvas.swift" \
    "$ROOT/Sources/TouchBarManager.swift" \
    "$ROOT/Sources/StudioEditorView.swift" \
    "$ROOT/Sources/AppDelegate.swift" \
    "$ROOT/Sources/main.swift" \
    -framework AppKit \
    -framework SwiftUI \
    -framework CoreAudio \
    -framework IOKit \
    -o "$BIN"

codesign --force --deep --sign - "$APP_DIR"
echo "Built: $APP_DIR"
