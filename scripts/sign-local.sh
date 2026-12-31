#!/bin/zsh
# Signs NudgeOS.app with a certificate made on this Mac, so macOS sees every update as the same app and keeps the
# microphone and Accessibility permissions. Usage: scripts/sign-local.sh path/to/NudgeOS.app
# The key lives in its own keychain, never in the login keychain, and never leaves this Mac. Any program running as you
# could use it to sign, so its folder is readable by you alone. To remove it, delete the folder below.
set -euo pipefail
APP="$1"; D="$HOME/Library/Application Support/NudgeOS/signing"; KC="$D/nudgeos.keychain-db"
umask 077
if [[ ! -s "$D/id" ]]; then
  mkdir -p "$D"; chmod 700 "$D"; T="$(mktemp -d "$D/new.XXXXXX")"; trap 'rm -rf "$T"' EXIT
  [[ -e "$KC" ]] && { echo "A half-made keychain is in the way: $KC" >&2; exit 1; }
  /usr/bin/openssl rand -hex 24 > "$D/pass"
  print -l '[req]' 'distinguished_name=d' 'x509_extensions=x' 'prompt=no' '[d]' 'CN=NudgeOS (this Mac only)' '[x]' \
    'basicConstraints=critical,CA:false' 'keyUsage=critical,digitalSignature' 'extendedKeyUsage=critical,codeSigning' > "$T/c.cnf"
  /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config "$T/c.cnf" -keyout "$T/k.pem" -out "$T/c.pem" 2>/dev/null
  /usr/bin/openssl pkcs12 -export -inkey "$T/k.pem" -in "$T/c.pem" -out "$T/c.p12" -passout "file:$D/pass"
  security create-keychain -p "$(<"$D/pass")" "$KC"
  security set-keychain-settings "$KC"
  security import "$T/c.p12" -k "$KC" -P "$(<"$D/pass")" -T /usr/bin/codesign >/dev/null
  security set-key-partition-list -S apple-tool:,apple: -s -k "$(<"$D/pass")" "$KC" >/dev/null 2>&1
  /usr/bin/openssl x509 -in "$T/c.pem" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g' > "$D/id"
fi
security unlock-keychain -p "$(<"$D/pass")" "$KC"
# codesign only looks in listed keychains: list ours for this moment, then put the list back.
list=("${(@f)$(security list-keychains -d user | sed 's/^ *"//; s/"$//')}")
{
  security list-keychains -d user -s $list "$KC"
  for f in "$APP"/Contents/Helpers/*/*; do [[ -L "$f" ]] || codesign --force --sign "$(<"$D/id")" --keychain "$KC" "$f" 2>/dev/null; done
  codesign --force --options runtime --preserve-metadata=entitlements --sign "$(<"$D/id")" --keychain "$KC" "$APP" 2>/dev/null
} always { security list-keychains -d user -s $list; security lock-keychain "$KC" }
codesign --verify --strict "$APP" && codesign -d -r- "$APP" 2>&1 | grep designated | sed -E 's/H"[0-9a-f]+"/<this Mac>/'
