#!/bin/sh
# One-time: copies the release secrets from ~/.config/ezcontrol/ into this repo's GitHub Actions secrets,
# and asks for TAP_TOKEN (a fine-grained token that can push to ricardoyang00/homebrew-tap).
# Requires the GitHub CLI logged in: brew install gh && gh auth login
set -e
cd "$(dirname "$0")/.."
REPO="ricardoyang00/ezcontrol"
SECRETS="$HOME/.config/ezcontrol"

for f in sparkle_ed25519.key release-signing.p12 release-signing.pass; do
  [ -f "$SECRETS/$f" ] || { echo "error: missing $SECRETS/$f; run ./scripts/setup-release-keys.sh" >&2; exit 1; }
done

gh secret set SPARKLE_ED_KEY --repo "$REPO" < "$SECRETS/sparkle_ed25519.key"
base64 < "$SECRETS/release-signing.p12" | tr -d '\n' | gh secret set RELEASE_P12_BASE64 --repo "$REPO"
gh secret set RELEASE_P12_PASSWORD --repo "$REPO" < "$SECRETS/release-signing.pass"
echo "Uploaded SPARKLE_ED_KEY, RELEASE_P12_BASE64, RELEASE_P12_PASSWORD."

if gh secret list --repo "$REPO" | grep -q '^TAP_TOKEN'; then
  echo "TAP_TOKEN already set."
else
  echo
  echo "Create a fine-grained token at https://github.com/settings/personal-access-tokens/new"
  echo "  Repository access: only ricardoyang00/homebrew-tap   Permissions: Contents → Read and write"
  echo "Then paste it here:"
  gh secret set TAP_TOKEN --repo "$REPO"
fi
