#!/bin/sh
# Builds and publishes a release: universal app → DMG → Sparkle appcast → GitHub release → Homebrew cask.
# Normally run by GitHub Actions when ./scripts/tag-release.sh pushes a v<version> tag.
#
#   ./scripts/release.sh <version> --dry-run  build, sign and print everything; publish nothing (local or CI)
#   ./scripts/release.sh <version>            publish; CI only, for an existing v<version> tag
#
# Secrets come from environment variables when set (CI), otherwise from ~/.config/ezcontrol/
# (created by ./scripts/setup-release-keys.sh):
#   SPARKLE_ED_KEY        contents of sparkle_ed25519.key
#   RELEASE_P12_BASE64    base64 of release-signing.p12
#   RELEASE_P12_PASSWORD  contents of release-signing.pass
#   TAP_TOKEN             token that can push to the Homebrew tap (publish only)
#   GH_TOKEN              token that can create releases in this repo (publish only; CI provides it)
#
# Signing: the app is signed with the self-signed "EZControl Release Signing" identity (a stable
# signature, so users keep Accessibility permission across updates). It is not notarized, which needs
# the Apple Developer Program; the cask clears the quarantine flag so Gatekeeper lets it open.
# Updates: Sparkle reads appcast.xml from the latest GitHub release; the DMG is EdDSA-signed.
set -e
cd "$(dirname "$0")/.."

VERSION="$1"
DRY_RUN=0
[ "$2" = "--dry-run" ] && DRY_RUN=1
REPO="ricardoyang00/ezcontrol"
TAP_REPO="ricardoyang00/homebrew-tap"
DMG=build/EZControl.dmg
APPCAST=build/appcast.xml
SECRETS="$HOME/.config/ezcontrol"
IDENTITY="EZControl Release Signing"
SIGN_UPDATE=.build/artifacts/sparkle/Sparkle/bin/sign_update

die() { echo "error: $*" >&2; exit 1; }

echo "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "usage: $0 <version> [--dry-run]   (version: major.minor.patch, e.g. 1.0.0)"
if [ "$DRY_RUN" = 0 ]; then
  [ "$CI" = "true" ] || die "publishing runs in GitHub Actions; start it with ./scripts/tag-release.sh $VERSION"
  [ "$(git describe --exact-match --tags HEAD 2>/dev/null)" = "v$VERSION" ] || die "HEAD is not tagged v$VERSION"
  [ -n "$TAP_TOKEN" ] || die "TAP_TOKEN is not set"
  command -v gh >/dev/null || die "GitHub CLI not found"
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT   # replaced by the full cleanup once the keychain exists

echo "==> Testing"
./scripts/test.sh >/dev/null
swift package resolve >/dev/null

# Secrets: environment (CI) or ~/.config/ezcontrol (local), written to private temp files.
ED_KEY="$WORK/sparkle_ed25519.key"
P12="$WORK/release-signing.p12"
P12_PASS="$WORK/release-signing.pass"
(
  umask 077
  if [ -n "$SPARKLE_ED_KEY" ]; then printf '%s' "$SPARKLE_ED_KEY" > "$ED_KEY"; else cp "$SECRETS/sparkle_ed25519.key" "$ED_KEY"; fi
  if [ -n "$RELEASE_P12_BASE64" ]; then printf '%s' "$RELEASE_P12_BASE64" | base64 --decode > "$P12"; else cp "$SECRETS/release-signing.p12" "$P12"; fi
  if [ -n "$RELEASE_P12_PASSWORD" ]; then printf '%s' "$RELEASE_P12_PASSWORD" > "$P12_PASS"; else cp "$SECRETS/release-signing.pass" "$P12_PASS"; fi
) || die "release secrets not found; run ./scripts/setup-release-keys.sh (local) or set the repository secrets (CI)"

# Temporary keychain holding the release identity; removed (and the search list restored) on exit.
KEYCHAIN="$WORK/release.keychain-db"
KC_PASS=$(/usr/bin/openssl rand -base64 18)
ORIG_KEYCHAINS=$(security list-keychains -d user | tr -d '"' | xargs)
cleanup() {
  security list-keychains -d user -s $ORIG_KEYCHAINS
  security delete-keychain "$KEYCHAIN" 2>/dev/null || true
  rm -rf "$WORK"
}
trap cleanup EXIT
security create-keychain -p "$KC_PASS" "$KEYCHAIN"
security set-keychain-settings "$KEYCHAIN"   # no auto-lock during the build
security unlock-keychain -p "$KC_PASS" "$KEYCHAIN"
security import "$P12" -k "$KEYCHAIN" -P "$(tr -d '\n' < "$P12_PASS")" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$KC_PASS" "$KEYCHAIN" >/dev/null
security list-keychains -d user -s $ORIG_KEYCHAINS "$KEYCHAIN"

echo "==> Building universal EZControl $VERSION"
UNIVERSAL=1 VERSION="$VERSION" EZ_SIGN_IDENTITY="$IDENTITY" ./scripts/build-app.sh
# build-app.sh re-renders the logos; keep the committed ones untouched.
git checkout -q -- docs/logo.png docs/logo-dark.png 2>/dev/null || true

echo "==> Packaging $DMG"
mkdir "$WORK/dmg"
cp -R build/EZControl.app "$WORK/dmg/"
ln -s /Applications "$WORK/dmg/Applications"
rm -f "$DMG"
# hdiutil occasionally fails with "Resource busy" on CI runners; retry a few times.
for attempt in 1 2 3; do
  hdiutil create -quiet -volname "EZControl" -srcfolder "$WORK/dmg" -ov -format UDZO "$DMG" && break
  [ "$attempt" = 3 ] && die "hdiutil create failed"
  sleep 5
done
SHA=$(shasum -a 256 "$DMG" | awk '{print $1}')

echo "==> Signing the update and writing $APPCAST"
ED_SIG=$("$SIGN_UPDATE" -p --ed-key-file "$ED_KEY" "$DMG")
LENGTH=$(stat -f %z "$DMG")
DOWNLOAD="https://github.com/$REPO/releases/download/v$VERSION/EZControl.dmg"
cat > "$APPCAST" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>EZControl</title>
    <link>https://github.com/$REPO</link>
    <item>
      <title>EZControl $VERSION</title>
      <pubDate>$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")</pubDate>
      <sparkle:version>$VERSION</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <sparkle:fullReleaseNotesLink>https://github.com/$REPO/releases/tag/v$VERSION</sparkle:fullReleaseNotesLink>
      <enclosure url="$DOWNLOAD" type="application/octet-stream" sparkle:edSignature="$ED_SIG" length="$LENGTH"/>
    </item>
  </channel>
</rss>
EOF
xmllint --noout "$APPCAST"

CASK=$(cat <<EOF
cask "ezcontrol" do
    version "$VERSION"
    sha256 "$SHA"
    url "https://github.com/$REPO/releases/download/v#{version}/EZControl.dmg"
    name "EZControl"
    desc "Turn your phone into a trackpad and slide remote for your Mac"
    homepage "https://github.com/$REPO"
    depends_on macos: ">= :ventura"
    # Updates itself with Sparkle; \`brew upgrade --greedy\` also works.
    auto_updates true
    app "EZControl.app"
    postflight do
        # Not notarized (no Apple Developer Program): clear quarantine so Gatekeeper lets it open.
        system_command "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "#{appdir}/EZControl.app"]
    end
    uninstall quit: "com.ezcontrol.app"
    zap trash: [
        "~/Library/Preferences/com.ezcontrol.app.plist",
        "~/Library/Caches/com.ezcontrol.app",
        "~/Library/HTTPStorages/com.ezcontrol.app",
    ]
    caveats <<~EOS
        EZControl needs Accessibility access to move the pointer:
          System Settings > Privacy & Security > Accessibility > enable EZControl
    EOS
end
EOF
)

if [ "$DRY_RUN" = 1 ]; then
  echo "==> Dry run: nothing published"
  echo "    DMG:     $DMG ($SHA)"
  echo "    Appcast: $APPCAST"
  cat "$APPCAST"
  echo "$CASK"
  exit 0
fi

echo "==> Creating the GitHub release v$VERSION"
gh release create "v$VERSION" "$DMG" "$APPCAST" --repo "$REPO" --verify-tag \
  --title "EZControl v$VERSION" --generate-notes

echo "==> Updating Homebrew cask in $TAP_REPO"
git clone -q --depth 1 "https://x-access-token:$TAP_TOKEN@github.com/$TAP_REPO.git" "$WORK/tap"
mkdir -p "$WORK/tap/Casks"
printf '%s\n' "$CASK" > "$WORK/tap/Casks/ezcontrol.rb"
git -C "$WORK/tap" add Casks/ezcontrol.rb
git -C "$WORK/tap" -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
  commit -q -m "ezcontrol v$VERSION"
git -C "$WORK/tap" push -q

echo "==> Released EZControl v$VERSION"
echo "    brew install --cask ricardoyang00/tap/ezcontrol"
