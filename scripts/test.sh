#!/bin/sh
# Runs swift-testing with only the Command Line Tools installed (no Xcode).
set -e
cd "$(dirname "$0")/.."
D=/Library/Developer/CommandLineTools/Library/Developer
F=$D/Frameworks
exec swift test \
  -Xswiftc -F -Xswiftc "$F" \
  -Xlinker -F -Xlinker "$F" \
  -Xlinker -rpath -Xlinker "$F" \
  -Xlinker -rpath -Xlinker "$D/usr/lib" "$@"
