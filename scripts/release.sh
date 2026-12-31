#!/bin/zsh
# Packs a built Jarvis.app for a release: Jarvis.zip and install.sh, which knows the zip's checksum.
# Usage: scripts/release.sh "What is new, in one line"   (after scripts/build.sh)   Result: ~/Library/Caches/jarvis/release
# It also signs update.txt, which running apps check before they update themselves. The key never enters this repository.
set -euo pipefail
cd "$(dirname "$0")/.."
CACHE="${JARVIS_CACHE:-$HOME/Library/Caches/jarvis}"; APP="${OUT:-$CACHE/build}/Jarvis.app"; TO="$CACHE/release"
codesign --verify --strict "$APP"
rm -rf "$TO"; mkdir -p "$TO/pack"
ditto "$APP" "$TO/pack/Jarvis.app"
cp scripts/sign-local.sh "$TO/pack/"
ditto -ck --norsrc "$TO/pack" "$TO/Jarvis.zip"
rm -rf "$TO/pack"
V="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
sed -e "s/@VERSION@/$V/" -e "s/@SHA@/$(shasum -a 256 "$TO/Jarvis.zip" | cut -d' ' -f1)/" scripts/install.sh > "$TO/install.sh"
KEY="${JARVIS_UPDATE_KEY:-$HOME/.config/jarvis-release/update-key.pem}"
printf 'Jarvis update 1\n%s\n%s\n%s\n' "$V" "$(shasum -a 256 "$TO/Jarvis.zip" | cut -d' ' -f1)" "${1:?Say what is new, in one line}" > "$TO/update"
{ /usr/bin/openssl dgst -sha256 -sign "$KEY" "$TO/update" | base64; cat "$TO/update"; } > "$TO/update.txt"
rm "$TO/update"
echo "$V"; ls -l "$TO"
