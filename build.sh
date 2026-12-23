#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="DualClock"
DISPLAY_APP_NAME="双城时钟"
APP_BUNDLE="$ROOT_DIR/dist/$DISPLAY_APP_NAME.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"
RESOURCES_DIR="$APP_BUNDLE/Contents/Resources"

rm -rf "$APP_BUNDLE" "$ROOT_DIR/dist/DualClock.app"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR/zh-Hans.lproj" "$RESOURCES_DIR/zh_CN.lproj" "$RESOURCES_DIR/en.lproj"

echo "Compiling $APP_NAME..."
mkdir -p /tmp/dualclock-module-cache
swiftc \
  -O \
  -swift-version 5 \
  -module-cache-path /tmp/dualclock-module-cache \
  -framework AppKit \
  -framework SwiftUI \
  -framework Combine \
  "$ROOT_DIR/Sources/CityModel.swift" \
  "$ROOT_DIR/Sources/ClockStore.swift" \
  "$ROOT_DIR/Sources/FloatingPanel.swift" \
  "$ROOT_DIR/Sources/ContentView.swift" \
  "$ROOT_DIR/Sources/AppDelegate.swift" \
  "$ROOT_DIR/Sources/main.swift" \
  -o "$MACOS_DIR/$APP_NAME"

echo "Generating AppIcon.icns..."
swiftc -O -swift-version 5 -module-cache-path /tmp/dualclock-module-cache -framework AppKit "$ROOT_DIR/generate_icon.swift" -o /tmp/generate_icon
/tmp/generate_icon "$RESOURCES_DIR/AppIcon.icns" "$ROOT_DIR/dist/AppIcon_preview.png"

cat > "$RESOURCES_DIR/zh-Hans.lproj/InfoPlist.strings" << 'EOF'
"CFBundleDisplayName" = "双城时钟";
"CFBundleName" = "双城时钟";
EOF
cp "$RESOURCES_DIR/zh-Hans.lproj/InfoPlist.strings" "$RESOURCES_DIR/zh_CN.lproj/InfoPlist.strings"
cp "$RESOURCES_DIR/zh-Hans.lproj/InfoPlist.strings" "$RESOURCES_DIR/en.lproj/InfoPlist.strings"

cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleDisplayName</key>
    <string>双城时钟</string>
    <key>CFBundleExecutable</key>
    <string>DualClock</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.DualClockWidget</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>双城时钟</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.2</string>
    <key>CFBundleVersion</key>
    <string>3</string>
    <key>LSHasLocalizedDisplayName</key>
    <true/>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP_BUNDLE" 2>/dev/null || true

echo "Built successfully: $APP_BUNDLE"
