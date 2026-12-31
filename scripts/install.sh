#!/bin/zsh
# Installs or updates Jarvis without building it. It downloads one release (20 MB), checks it, signs it with a
# certificate made on this Mac, and opens the app, which then asks which models you want.
# It never asks for a password and never uses sudo.
#   curl -fsSL https://github.com/ayushlodhi11/jarvis/releases/latest/download/install.sh | zsh
set -euo pipefail

VERSION=@VERSION@
SHA=@SHA@

main() {
    [[ "$(uname -m)" == arm64 ]] || { echo "Jarvis needs a Mac with an Apple chip."; exit 1; }
    [[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ]] || { echo "Jarvis needs macOS 15 or newer."; exit 1; }
    local from="${JARVIS_FROM:-https://github.com/ayushlodhi11/jarvis/releases/download/v$VERSION}"
    TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
    echo "1/3  Jarvis $VERSION"
    curl -fL --retry 3 --progress-bar "$from/Jarvis.zip" -o "$TMP/Jarvis.zip"
    [[ "$(shasum -a 256 "$TMP/Jarvis.zip" | cut -d' ' -f1)" == "$SHA" ]] || { echo "The download is not the file I expected. I stopped."; exit 1; }
    ditto -xk "$TMP/Jarvis.zip" "$TMP/new"
    echo "2/3  Signing it for this Mac"
    zsh "$TMP/new/sign-local.sh" "$TMP/new/Jarvis.app" >/dev/null
    local apps="${JARVIS_APPS:-}"
    if [[ -z "$apps" ]]; then
        apps=/Applications
        [[ -w "$apps" && ! -d "$HOME/Applications/Jarvis.app" && ! -d "$HOME/Applications/NudgeOS.app" ]] || apps="$HOME/Applications"
    fi
    mkdir -p "$apps"
    echo "3/3  Putting it in $apps"
    if pkill -f "^$apps/(Jarvis.app/Contents/MacOS/Jarvis|NudgeOS.app/Contents/MacOS/NudgeOS)"; then sleep 1; fi
    # The old app goes only when the new one is in place beside it.
    rm -rf "$apps/Jarvis.new.app"
    ditto "$TMP/new/Jarvis.app" "$apps/Jarvis.new.app"
    rm -rf "$apps/Jarvis.app"
    mv "$apps/Jarvis.new.app" "$apps/Jarvis.app"
    # Its name until 0.8. Two of them would fight for the same keys.
    if [[ "$(defaults read "$apps/NudgeOS.app/Contents/Info" CFBundleIdentifier 2>/dev/null)" == io.github.ayushlodhi11.nudgeos ]]; then rm -rf "$apps/NudgeOS.app"; fi
    [[ -n "${JARVIS_APPS:-}" ]] || open "$apps/Jarvis.app"
    echo "\nReady. Pick your models in the box that opened. Control+Space opens it again."
}
main "$@"
