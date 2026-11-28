#!/bin/sh
# Builds build/EZControl.app (release). Needs only the Xcode Command Line Tools.
#
# Environment:
#   UNIVERSAL=1            build for Apple Silicon and Intel (lipo'd universal binary)
#   VERSION=1.2.3          stamp this version into Info.plist
#   EZ_SIGN_IDENTITY=...   codesign identity; "-" forces ad-hoc. Default: your Apple Development
#                          certificate if present (keeps Accessibility permission across local rebuilds).
set -e
cd "$(dirname "$0")/.."

APP=build/EZControl.app
rm -rf "$APP" build/AppIcon.iconset
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"

if [ "$UNIVERSAL" = "1" ]; then
  swift build -c release --triple arm64-apple-macosx13.0
  swift build -c release --triple x86_64-apple-macosx13.0
  lipo -create -output "$APP/Contents/MacOS/EZControl" \
    .build/arm64-apple-macosx/release/EZControl .build/x86_64-apple-macosx/release/EZControl
else
  swift build -c release
  cp .build/release/EZControl "$APP/Contents/MacOS/EZControl"
fi
BIN="$APP/Contents/MacOS/EZControl"

# Sparkle (auto-updates); the binary's rpath points at Contents/Frameworks.
SPARKLE=$(find .build/artifacts -path '*Sparkle.xcframework/macos-*/Sparkle.framework' -maxdepth 6 | head -1)
[ -n "$SPARKLE" ] || { echo "error: Sparkle.framework not found; run swift package resolve" >&2; exit 1; }
ditto "$SPARKLE" "$APP/Contents/Frameworks/Sparkle.framework"

cp Resources/Info.plist "$APP/Contents/Info.plist"
if [ -n "$VERSION" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"
fi

"$BIN" --render-icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
"$BIN" --render-logo docs/logo.png light
"$BIN" --render-logo docs/logo-dark.png dark

# Sign with a stable identity so macOS keeps the Accessibility permission across rebuilds.
# Ad-hoc signatures are tied to the exact binary hash, so each rebuild looks like a new app.
IDENTITY="${EZ_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk -F'"' '/Apple Development|Developer ID Application/ {print $2; exit}')}"
if [ -z "$IDENTITY" ]; then
  echo "warning: no signing certificate found; ad-hoc signing (Accessibility must be re-granted after each rebuild)"
  IDENTITY="-"
fi
# The embedded framework (and its helper tools) must carry the same signature as the app.
codesign --force --deep --sign "$IDENTITY" "$APP/Contents/Frameworks/Sparkle.framework"
codesign --force --sign "$IDENTITY" "$APP"
codesign --verify --deep --strict "$APP"
echo "Built $APP"
