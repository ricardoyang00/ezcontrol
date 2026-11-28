#!/bin/sh
# One-time setup of the two release secrets, stored outside the repo in ~/.config/ezcontrol/:
#   sparkle_ed25519.key        Sparkle EdDSA private key (signs updates; its public key is in Info.plist)
#   release-signing.p12/.pass  self-signed code-signing identity "EZControl Release Signing"
#                              (a stable signature, so users keep Accessibility permission across updates)
#
# Back these files up (e.g. in a password manager). If they're lost, existing users can't
# auto-update to builds signed with new keys.
# Safe to re-run: existing keys are kept, and the public key is printed again.
set -e
DIR="$HOME/.config/ezcontrol"
mkdir -p "$DIR"
chmod 700 "$DIR"

ED_KEY="$DIR/sparkle_ed25519.key"
P12="$DIR/release-signing.p12"
PASS="$DIR/release-signing.pass"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# Sparkle EdDSA key: base64 of the 32-byte Ed25519 seed (the format `sign_update --ed-key-file` reads).
if [ ! -f "$ED_KEY" ]; then
  cat > "$TMP/gen.swift" <<'EOF'
import CryptoKit
import Foundation
let key = Curve25519.Signing.PrivateKey()
print(key.rawRepresentation.base64EncodedString())
EOF
  (umask 077; swift "$TMP/gen.swift" > "$ED_KEY")
  echo "Created $ED_KEY"
fi

cat > "$TMP/pub.swift" <<'EOF'
import CryptoKit
import Foundation
let seed = Data(base64Encoded: CommandLine.arguments[1].trimmingCharacters(in: .whitespacesAndNewlines))!
print(try! Curve25519.Signing.PrivateKey(rawRepresentation: seed).publicKey.rawRepresentation.base64EncodedString())
EOF
PUBLIC=$(swift "$TMP/pub.swift" "$(cat "$ED_KEY")")

# Self-signed code-signing certificate (10 years). macOS's LibreSSL writes a .p12 that `security` can import.
if [ ! -f "$P12" ]; then
  cat > "$TMP/cert.cnf" <<'EOF'
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = EZControl Release Signing
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
EOF
  /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$TMP/cert.cnf" \
    -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null
  (umask 077; /usr/bin/openssl rand -base64 24 > "$PASS")
  (umask 077; /usr/bin/openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -name "EZControl Release Signing" -out "$P12" -passout "file:$PASS")
  echo "Created $P12"
fi

echo
echo "Sparkle public key (Resources/Info.plist → SUPublicEDKey):"
echo "  $PUBLIC"
