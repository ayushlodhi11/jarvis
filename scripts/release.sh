#!/bin/zsh
# Packs a built NudgeOS.app for a release: NudgeOS.zip and install.sh, which knows the zip's checksum.
# Usage: scripts/release.sh "What is new, in one line"   (after scripts/build.sh)   Result: ~/Library/Caches/nudgeos/release
# It also signs update.txt, which running apps check before they update themselves. The key never enters this repository.
set -euo pipefail
cd "$(dirname "$0")/.."
CACHE="${NUDGEOS_CACHE:-$HOME/Library/Caches/nudgeos}"; APP="${OUT:-$CACHE/build}/NudgeOS.app"; TO="$CACHE/release"
codesign --verify --strict "$APP"
rm -rf "$TO"; mkdir -p "$TO/pack"
ditto "$APP" "$TO/pack/NudgeOS.app"
cp scripts/sign-local.sh "$TO/pack/"
ditto -ck --norsrc "$TO/pack" "$TO/NudgeOS.zip"
rm -rf "$TO/pack"
V="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
sed -e "s/@VERSION@/$V/" -e "s/@SHA@/$(shasum -a 256 "$TO/NudgeOS.zip" | cut -d' ' -f1)/" scripts/install.sh > "$TO/install.sh"
KEY="${NUDGEOS_UPDATE_KEY:-$HOME/.config/nudgeos-release/update-key.pem}"
printf 'NudgeOS update 1\n%s\n%s\n%s\n' "$V" "$(shasum -a 256 "$TO/NudgeOS.zip" | cut -d' ' -f1)" "${1:?Say what is new, in one line}" > "$TO/update"
{ /usr/bin/openssl dgst -sha256 -sign "$KEY" "$TO/update" | base64; cat "$TO/update"; } > "$TO/update.txt"
rm "$TO/update"
echo "$V"; ls -l "$TO"
