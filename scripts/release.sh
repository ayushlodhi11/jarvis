#!/bin/zsh
# Packs a built NudgeOS.app for a release: NudgeOS.zip and install.sh, which knows the zip's checksum.
# Usage: scripts/release.sh   (after scripts/build.sh)   Result: ~/Library/Caches/nudgeos/release
set -euo pipefail
cd "$(dirname "$0")/.."
CACHE="${NUDGEOS_CACHE:-$HOME/Library/Caches/nudgeos}"; APP="${OUT:-$CACHE/build}/NudgeOS.app"; TO="$CACHE/release"
codesign --verify --strict "$APP"
rm -rf "$TO"; mkdir -p "$TO/pack"
ditto "$APP" "$TO/pack/NudgeOS.app"
cp scripts/sign-local.sh scripts/get-models.sh "$TO/pack/"
ditto -ck --norsrc "$TO/pack" "$TO/NudgeOS.zip"
rm -rf "$TO/pack"
V="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
sed -e "s/@VERSION@/$V/" -e "s/@SHA@/$(shasum -a 256 "$TO/NudgeOS.zip" | cut -d' ' -f1)/" scripts/install.sh > "$TO/install.sh"
echo "$V"; ls -l "$TO"
