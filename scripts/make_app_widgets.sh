#!/bin/bash
# Construye Biblia.app CON la extensión de widgets y la firma con la identidad de desarrollo (equipo real),
# necesaria para el App Group que comparte datos app<->widget. Requiere Xcode (no solo las Command Line Tools)
# y una identidad «Apple Development» en el Llavero.
#
#   SIGN_ID="Apple Development: tu@correo (TEAMID)"   scripts/make_app_widgets.sh
# Si no se indica SIGN_ID, usa la primera identidad «Apple Development» disponible.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d ' \n' < "$ROOT/VERSION")"
APP="$ROOT/build/Biblia.app"
DEVDIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
GROUP="group.org.biblia.lector"

# --- identidad de firma ---
if [ -z "${SIGN_ID:-}" ]; then
  SIGN_ID="$(security find-identity -v -p codesigning | grep "Apple Development" | head -1 | sed -E 's/.*"(.*)"/\1/')"
fi
[ -n "$SIGN_ID" ] || { echo "ERROR: no hay identidad 'Apple Development'. Abre Xcode > Settings > Accounts y añade tu Apple ID." >&2; exit 1; }
echo "Firmando con: $SIGN_ID"

# --- 1) app (SwiftPM, release) ---
cd "$ROOT/App"
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/PlugIns"
cp "$BIN_DIR/BibliaApp" "$APP/Contents/MacOS/Biblia"
cp "$ROOT/App/Icon/Biblia.icns" "$APP/Contents/Resources/Biblia.icns"
cp -R "$BIN_DIR/BibliaApp_BibliaCore.bundle" "$APP/Contents/Resources/"
[ -d "$BIN_DIR/GRDB_GRDB.bundle" ] && cp -R "$BIN_DIR/GRDB_GRDB.bundle" "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>org.biblia.lector</string>
  <key>CFBundleName</key><string>Biblia</string>
  <key>CFBundleDisplayName</key><string>Biblia</string>
  <key>CFBundleExecutable</key><string>Biblia</string>
  <key>CFBundleIconFile</key><string>Biblia</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.reference</string>
  <key>NSHumanReadableCopyright</key><string>Texto bíblico de dominio público. Ver Acerca de.</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLName</key><string>org.biblia.lector.deeplink</string>
      <key>CFBundleURLSchemes</key><array><string>biblia</string></array>
    </dict>
  </array>
</dict>
</plist>
PLIST

# --- 2) extensión de widgets (Xcode, release, sin firmar) ---
echo "Compilando la extensión de widgets…"
cd "$ROOT"
command -v xcodegen >/dev/null && xcodegen generate >/dev/null
DEVELOPER_DIR="$DEVDIR" xcodebuild -project BibliaWidgets.xcodeproj -scheme BibliaWidgets \
  -configuration Release -derivedDataPath build/widgets CODE_SIGNING_ALLOWED=NO build >/dev/null
APPEX_SRC="$ROOT/build/widgets/Build/Products/Release/BibliaWidgets.appex"
[ -d "$APPEX_SRC" ] || { echo "ERROR: no se generó $APPEX_SRC" >&2; exit 1; }
cp -R "$APPEX_SRC" "$APP/Contents/PlugIns/BibliaWidgets.appex"

# --- 3) firmar: primero la extensión (de dentro hacia fuera), luego la app ---
codesign --force --timestamp=none --sign "$SIGN_ID" \
  --entitlements "$ROOT/App/Sources/BibliaWidgets/BibliaWidgets.entitlements" \
  "$APP/Contents/PlugIns/BibliaWidgets.appex"
codesign --force --timestamp=none --sign "$SIGN_ID" \
  --entitlements "$ROOT/App/Sources/BibliaApp/Biblia.entitlements" \
  "$APP"

echo "--- verificación ---"
codesign -dv --entitlements - "$APP" 2>&1 | grep -E "application-groups|Authority|Identifier" | head -6 || true
codesign --verify --deep --strict "$APP" && echo "firma válida"

# --- 4) instalar ---
rm -rf "/Applications/Biblia.app"
cp -R "$APP" "/Applications/Biblia.app"
xattr -dr com.apple.quarantine "/Applications/Biblia.app" 2>/dev/null || true
echo "OK: instalada en /Applications/Biblia.app (v$VERSION, con widgets)"
echo "Abre la app una vez para que el sistema registre los widgets; luego añádelos desde el Centro de Notificaciones o el escritorio."
