#!/bin/zsh
# Builds Jarvis.app in ~/Library/Caches/jarvis/build. Usage: scripts/build.sh [signing identity]   (default: ad hoc)
set -euo pipefail
cd "$(dirname "$0")/.."
export BLOOD_TOOLCHAIN=local
CACHE="${JARVIS_CACHE:-$HOME/Library/Caches/jarvis}"
BLOOD="${BLOOD:-$CACHE/hex/.toolchain/live-c816a996a/bin/blood}"; LLAMA="${LLAMA:-$CACHE/llama}"; ID="${1:--}"; OUT="${OUT:-$CACHE/build}"; APP="$OUT/Jarvis.app"
rm -rf "$OUT/Jarvis.app"; mkdir -p $APP/Contents/MacOS $APP/Contents/Resources
"$BLOOD" build jarvis.main --release -o "$OUT/jarvis"
cp "$OUT/jarvis" $APP/Contents/MacOS/Jarvis
cp vendor/transcribe/metallib/*.metallib $APP/Contents/Resources/
mkdir -p $APP/Contents/Helpers/llama
cp "$LLAMA/LICENSE" $APP/Contents/Resources/llama-LICENSE.txt
cp host/pets/pets.{js,css} host/tour/tour.{js,css} $APP/Contents/Resources/
cp LICENSE THIRD_PARTY_NOTICES.md $APP/Contents/Resources/
cp -P "$LLAMA"/llama-server "$LLAMA"/*.dylib $APP/Contents/Helpers/llama/
for f in $APP/Contents/Helpers/llama/*; do [ -L $f ] || codesign --force --sign "$ID" $f 2>/dev/null; done
mkdir -p $APP/Contents/Helpers/ccusage
cp "${CCUSAGE:-$CACHE/ccusage}"/{ccusage,LICENSE} $APP/Contents/Helpers/ccusage/
mv $APP/Contents/Helpers/ccusage/LICENSE $APP/Contents/Resources/ccusage-LICENSE.txt
codesign --force --sign "$ID" $APP/Contents/Helpers/ccusage/ccusage 2>/dev/null
cat > $APP/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.ayushlodhi11.nudgeos</string>
<key>CFBundleName</key><string>Jarvis</string>
<key>CFBundleExecutable</key><string>Jarvis</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.10.1</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSUIElement</key><true/>
<key>NSMicrophoneUsageDescription</key><string>To turn your voice into words on this Mac. The sound is never sent, and saved only when you record a voice note.</string>
<key>NSLocalNetworkUsageDescription</key><string>To keep your own Macs the same right away, when sync is on. Everything is locked with your sync password.</string>
<key>NSBonjourServices</key><array><string>_jarvis-app._tcp</string></array>
</dict></plist>
P
cat > "$OUT/mic.entitlements" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>com.apple.security.device.audio-input</key><true/></dict></plist>
P
codesign --force --options runtime --entitlements "$OUT/mic.entitlements" --sign "$ID" $APP
codesign --verify --strict $APP && du -sh $APP
