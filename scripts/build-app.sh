#!/bin/sh
# Builds build/EZControl.app (release, ad-hoc signed). Needs only the Command Line Tools.
set -e
cd "$(dirname "$0")/.."
swift build -c release
BIN=.build/release/EZControl
APP=build/EZControl.app
rm -rf "$APP" build/AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/EZControl"
cp Resources/Info.plist "$APP/Contents/Info.plist"
"$BIN" --render-icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
cp build/AppIcon.iconset/icon_512x512@2x.png docs/logo.png
# Sign with a stable identity so macOS keeps the Accessibility permission across rebuilds.
# Ad-hoc signatures are tied to the exact binary hash, so each rebuild looks like a new app.
IDENTITY="${EZ_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk -F'"' '/Apple Development|Developer ID Application/ {print $2; exit}')}"
if [ -n "$IDENTITY" ]; then
  codesign --force --sign "$IDENTITY" "$APP"
else
  echo "warning: no signing certificate found; ad-hoc signing (Accessibility must be re-granted after each rebuild)"
  codesign --force --sign - "$APP"
fi
echo "Built $APP"
