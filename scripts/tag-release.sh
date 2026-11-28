#!/bin/sh
# Starts a release: checks main is clean and in sync, then tags v<version> and pushes the tag.
# The GitHub Actions "Release" workflow takes it from there (.github/workflows/release.yml).
#
#   ./scripts/tag-release.sh <version>    e.g. 1.0.0
set -e
cd "$(dirname "$0")/.."

VERSION="$1"
die() { echo "error: $*" >&2; exit 1; }

echo "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "usage: $0 <version>   (major.minor.patch, e.g. 1.0.0)"
[ "$(git rev-parse --abbrev-ref HEAD)" = "main" ] || die "switch to main first"
[ -z "$(git status --porcelain)" ] || die "working tree not clean"
git fetch -q --tags origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || die "main is not in sync with origin/main (git pull)"
git rev-parse -q --verify "refs/tags/v$VERSION" >/dev/null && die "tag v$VERSION already exists"

echo "==> Running tests"
./scripts/test.sh >/dev/null

git tag -a "v$VERSION" -m "EZControl v$VERSION"
git push -q origin "v$VERSION"
echo "==> Pushed v$VERSION. Follow the release at https://github.com/ricardoyang00/ezcontrol/actions"
