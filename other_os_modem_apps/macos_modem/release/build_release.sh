#!/usr/bin/env bash
# Build Neo macOS Modem release + DMG + zip for sharing.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# Prefer FVM from repo root when available.
if command -v fvm >/dev/null 2>&1; then
  FLUTTER=(fvm flutter)
elif [[ -x "$ROOT/../../.fvm/flutter_sdk/bin/flutter" ]]; then
  FLUTTER=("$ROOT/../../.fvm/flutter_sdk/bin/flutter")
else
  FLUTTER=(flutter)
fi

VERSION="$(grep '^version:' pubspec.yaml | awk '{print $2}' | cut -d+ -f1)"
APP_NAME="macos_modem"
DISPLAY_NAME="Neo macOS Modem"
RELEASE_DIR="$ROOT/build/release"
STAGING_DIR="$RELEASE_DIR/dmg-staging"
APP_SRC="$ROOT/build/macos/Build/Products/Release/${APP_NAME}.app"
ARCH="$(uname -m)"
ARTIFACT_BASE="Neo-MacOS-Modem-${VERSION}-${ARCH}"
DMG_PATH="$RELEASE_DIR/${ARTIFACT_BASE}.dmg"
ZIP_PATH="$RELEASE_DIR/${ARTIFACT_BASE}.zip"
CHECKSUMS_PATH="$RELEASE_DIR/SHA256SUMS.txt"
README_PATH="$RELEASE_DIR/README.txt"

echo "=== Neo macOS Modem — release build ==="
echo "Version: $VERSION"
echo ""

echo "→ flutter pub get"
"${FLUTTER[@]}" pub get

echo "→ flutter clean (avoid stale Xcode module cache)"
"${FLUTTER[@]}" clean

echo "→ flutter build macos --release"
"${FLUTTER[@]}" build macos --release

if [[ ! -d "$APP_SRC" ]]; then
  echo "ERROR: Release app not found at $APP_SRC" >&2
  exit 1
fi

echo "→ Preparing release folder"
rm -rf "$RELEASE_DIR"
mkdir -p "$STAGING_DIR"

cp -R "$APP_SRC" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

cat > "$README_PATH" <<EOF
Neo macOS Modem v${VERSION}
========================

USB AOA host bridge: NEO phone → Mac → Neo HTTP server.

Install
-------
1. Open ${ARTIFACT_BASE}.dmg
2. Drag "macos_modem" into Applications
3. Open from Applications (right-click → Open the first time if macOS blocks it)
4. Set your Neo server URL (e.g. http://<laptop-ip>:8080)
5. Plug NEO into this Mac via USB-C, then tap Start bridge

Requirements
------------
- macOS 11+ (Apple Silicon or Intel)
- USB-C cable: NEO → Mac
- Neo server running (see server/ in the main repo)

Files in this folder
--------------------
- ${ARTIFACT_BASE}.dmg   — recommended installer
- ${ARTIFACT_BASE}.zip   — portable .app archive
- SHA256SUMS.txt         — checksums

Built: $(date -u +"%Y-%m-%d %H:%M UTC")
EOF

echo "→ Creating DMG: $DMG_PATH"
hdiutil create \
  -volname "$DISPLAY_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH" >/dev/null

echo "→ Creating ZIP: $ZIP_PATH"
ditto -c -k --sequesterRsrc --keepParent "$APP_SRC" "$ZIP_PATH"

echo "→ Writing checksums"
(
  cd "$RELEASE_DIR"
  shasum -a 256 "$(basename "$DMG_PATH")" "$(basename "$ZIP_PATH")" > "$(basename "$CHECKSUMS_PATH")"
)

rm -rf "$STAGING_DIR"

echo ""
echo "Done."
echo "  App:  $APP_SRC"
echo "  DMG:  $DMG_PATH"
echo "  ZIP:  $ZIP_PATH"
echo "  Docs: $README_PATH"
echo ""
du -sh "$APP_SRC" "$DMG_PATH" "$ZIP_PATH"
