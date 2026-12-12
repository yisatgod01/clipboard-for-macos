#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_BUNDLE_NAME="Clipboard for macOS"
EXECUTABLE_NAME="ClipboardForMacOS"
ARCHIVE_PREFIX="Clipboard-for-macOS"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/${APP_BUNDLE_NAME}.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

UNIVERSAL=false
INSTALL=false
MAKE_ZIP=false
MAKE_DMG=false

for arg in "$@"; do
  case "$arg" in
    --universal) UNIVERSAL=true ;;
    --install)   INSTALL=true ;;
    --zip)       MAKE_ZIP=true ;;
    --dmg)       MAKE_DMG=true ;;
    -h|--help)
      echo "Usage: $0 [--universal] [--install] [--zip] [--dmg]"
      echo "  --universal  Build Universal Binary (x86_64 macOS 10.15+ & arm64 macOS 11.0+)"
      echo "  --install    Copy '${APP_BUNDLE_NAME}.app' to /Applications"
      echo "  --zip        Package build/${ARCHIVE_PREFIX}-*.zip"
      echo "  --dmg        Package build/${ARCHIVE_PREFIX}-*.dmg (with Applications shortcut)"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

if ! command -v swiftc >/dev/null 2>&1; then
  echo "Error: swiftc not found. Run 'xcode-select --install' first." >&2
  exit 1
fi

SDK_PATH="$(xcrun --show-sdk-path)"
SOURCES=(
  "$ROOT_DIR/Sources/Models/L10n.swift"
  "$ROOT_DIR/Sources/Models/ClipboardItem.swift"
  "$ROOT_DIR/Sources/Models/AppSettings.swift"
  "$ROOT_DIR/Sources/Services/ClipboardStore.swift"
  "$ROOT_DIR/Sources/Services/HotKeyManager.swift"
  "$ROOT_DIR/Sources/Services/PasteService.swift"
  "$ROOT_DIR/Sources/Services/LoginItemService.swift"
  "$ROOT_DIR/Sources/Services/SystemScreenshotService.swift"
  "$ROOT_DIR/Sources/Services/AppMover.swift"
  "$ROOT_DIR/Sources/UI/IconFactory.swift"
  "$ROOT_DIR/Sources/UI/ClipboardRowView.swift"
  "$ROOT_DIR/Sources/UI/ClipboardPopupController.swift"
  "$ROOT_DIR/Sources/UI/ShortcutRecorderView.swift"
  "$ROOT_DIR/Sources/UI/PreferencesWindowController.swift"
  "$ROOT_DIR/Sources/UI/OnboardingWindowController.swift"
  "$ROOT_DIR/Sources/AppDelegate.swift"
  "$ROOT_DIR/Sources/main.swift"
)

FRAMEWORKS=(
  -framework Cocoa
  -framework Carbon
  -framework ApplicationServices
  -framework ServiceManagement
)

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

if $UNIVERSAL; then
  echo "==> Compiling x86_64 (macOS 10.15+)..."
  swiftc -O -swift-version 5 \
    -sdk "$SDK_PATH" \
    -target x86_64-apple-macos10.15 \
    "${SOURCES[@]}" \
    "${FRAMEWORKS[@]}" \
    -o "$BUILD_DIR/${EXECUTABLE_NAME}_x86_64"

  echo "==> Compiling arm64 (macOS 11.0+)..."
  swiftc -O -swift-version 5 \
    -sdk "$SDK_PATH" \
    -target arm64-apple-macos11.0 \
    "${SOURCES[@]}" \
    "${FRAMEWORKS[@]}" \
    -o "$BUILD_DIR/${EXECUTABLE_NAME}_arm64"

  echo "==> Merging Universal Binary with lipo..."
  lipo -create \
    "$BUILD_DIR/${EXECUTABLE_NAME}_x86_64" \
    "$BUILD_DIR/${EXECUTABLE_NAME}_arm64" \
    -output "$MACOS_DIR/$EXECUTABLE_NAME"

  rm -f "$BUILD_DIR/${EXECUTABLE_NAME}_x86_64" "$BUILD_DIR/${EXECUTABLE_NAME}_arm64"
else
  ARCH="$(uname -m)"
  if [[ "$ARCH" == "arm64" ]]; then
    TARGET="arm64-apple-macos11.0"
  else
    TARGET="x86_64-apple-macos10.15"
  fi
  echo "==> Compiling native binary ($TARGET)..."
  swiftc -O -swift-version 5 \
    -sdk "$SDK_PATH" \
    -target "$TARGET" \
    "${SOURCES[@]}" \
    "${FRAMEWORKS[@]}" \
    -o "$MACOS_DIR/$EXECUTABLE_NAME"
fi

echo "==> Copying Info.plist..."
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

if command -v iconutil >/dev/null 2>&1; then
  echo "==> Generating AppIcon.icns..."
  ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
  rm -rf "$ICONSET_DIR"
  if swift "$ROOT_DIR/scripts/generate_icon.swift" "$ICONSET_DIR"; then
    iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns" || true
  fi
  rm -rf "$ICONSET_DIR"
fi

echo "==> Ad-hoc code signing..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Built: $APP_BUNDLE"
file "$MACOS_DIR/$EXECUTABLE_NAME"

if $UNIVERSAL; then
  ARTIFACT_SUFFIX="Universal"
else
  ARTIFACT_SUFFIX="$(uname -m)"
fi

if $MAKE_ZIP; then
  ZIP_NAME="${ARCHIVE_PREFIX}-${ARTIFACT_SUFFIX}.zip"
  echo "==> Creating archive: $BUILD_DIR/$ZIP_NAME"
  rm -f "$BUILD_DIR/$ZIP_NAME"
  (cd "$BUILD_DIR" && ditto -c -k --sequesterRsrc --keepParent "${APP_BUNDLE_NAME}.app" "$ZIP_NAME")
fi

if $MAKE_DMG; then
  DMG_NAME="${ARCHIVE_PREFIX}-${ARTIFACT_SUFFIX}.dmg"
  DMG_STAGE="$BUILD_DIR/dmg-stage"
  echo "==> Creating DMG installer: $BUILD_DIR/$DMG_NAME"
  rm -rf "$DMG_STAGE" "$BUILD_DIR/$DMG_NAME"
  mkdir -p "$DMG_STAGE"
  cp -R "$APP_BUNDLE" "$DMG_STAGE/"
  ln -s /Applications "$DMG_STAGE/Applications"
  cat > "$DMG_STAGE/README - First Launch.txt" <<'EOF'
Clipboard for macOS — First Launch Guide (최초 1회 실행 안내)

[English]
1. Drag "Clipboard for macOS.app" into the "Applications" folder.
2. Open Applications, right-click "Clipboard for macOS.app" -> Open -> click Open (one-time only).
   * After opening once, double-click and auto-launch work normally without warnings.
   * Support Apple Notarization ($99/yr): https://buymeacoffee.com/yisatgod01

[한국어]
1. "Clipboard for macOS.app"을 옆의 "Applications" 폴더로 드래그하세요.
2. 응용 프로그램(Applications) 폴더에서 앱을 우클릭 -> 열기 -> '열기' 클릭 (최초 1회만).
   * 한 번 열어두면 다음부터는 더블클릭과 재부팅 자동 실행 모두 경고 없이 바로 열립니다.
   * Apple 공증(연 $99) 후원하기: https://buymeacoffee.com/yisatgod01
EOF
  hdiutil create \
    -volname "$APP_BUNDLE_NAME" \
    -srcfolder "$DMG_STAGE" \
    -ov \
    -format UDZO \
    "$BUILD_DIR/$DMG_NAME"
  rm -rf "$DMG_STAGE"
fi

if $INSTALL; then
  echo "==> Installing to /Applications/${APP_BUNDLE_NAME}.app..."
  rm -rf "/Applications/${APP_BUNDLE_NAME}.app"
  cp -R "$APP_BUNDLE" "/Applications/${APP_BUNDLE_NAME}.app"
  echo "Done! Launch from /Applications/${APP_BUNDLE_NAME}.app"
fi
