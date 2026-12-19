#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="ClipMac"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/${APP_NAME}.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
ICONSET_DIR="$BUILD_DIR/${APP_NAME}.iconset"

echo "Building ${APP_NAME} (release)..."
cd "$ROOT_DIR"
if [[ -n "${CLIPMAC_SWIFTPM_ARGS:-}" ]]; then
  # shellcheck disable=SC2086
  swift build -c release $CLIPMAC_SWIFTPM_ARGS
  # shellcheck disable=SC2086
  BIN_PATH="$(swift build -c release $CLIPMAC_SWIFTPM_ARGS --show-bin-path)/${APP_NAME}"
else
  swift build -c release
  BIN_PATH="$(swift build -c release --show-bin-path)/${APP_NAME}"
fi
if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: built binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "Assembling ${APP_BUNDLE}..."
rm -rf "$APP_BUNDLE" "$ICONSET_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/${APP_NAME}"
chmod +x "$MACOS_DIR/${APP_NAME}"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleDisplayName</key>
  <string>ClipMac</string>
  <key>CFBundleExecutable</key>
  <string>ClipMac</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>com.sizan.ClipMac</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>ClipMac</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSSupportsAutomaticTermination</key>
  <false/>
</dict>
</plist>
PLIST

echo "Generating app icon..."
swift -module-cache-path "${CLANG_MODULE_CACHE_PATH:-/tmp/swift-module-cache}" "$ROOT_DIR/scripts/make_icon.swift" "$RESOURCES_DIR/AppIcon.icns"

echo "Signing ${APP_BUNDLE} (ad-hoc)..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Done: ${APP_BUNDLE}"
