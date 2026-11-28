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
codesign --force --sign - "$APP"
echo "Built $APP"
