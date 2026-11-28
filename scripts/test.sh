#!/bin/sh
# Runs the swift-testing suite with either full Xcode (e.g. CI) or only the Command Line Tools.
set -e
cd "$(dirname "$0")/.."
if xcode-select -p | grep -q CommandLineTools; then
  # The Command Line Tools ship Testing.framework but don't put it on the default search paths.
  D=/Library/Developer/CommandLineTools/Library/Developer
  F=$D/Frameworks
  exec swift test \
    -Xswiftc -F -Xswiftc "$F" \
    -Xlinker -F -Xlinker "$F" \
    -Xlinker -rpath -Xlinker "$F" \
    -Xlinker -rpath -Xlinker "$D/usr/lib" "$@"
fi
exec swift test "$@"
