#!/bin/zsh
# Installs or updates NudgeOS without building it. It downloads one release, checks it, signs it with a certificate made
# on this Mac, gets the speech model, and opens the app. It never asks for a password and never uses sudo.
#   curl -fsSL https://github.com/ayushlodhi11/nudgeos/releases/latest/download/install.sh | zsh
set -euo pipefail

VERSION=@VERSION@
SHA=@SHA@

main() {
    [[ "$(uname -m)" == arm64 ]] || { echo "NudgeOS needs a Mac with an Apple chip."; exit 1; }
    [[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ]] || { echo "NudgeOS needs macOS 15 or newer."; exit 1; }
    local from="${NUDGEOS_FROM:-https://github.com/ayushlodhi11/nudgeos/releases/download/v$VERSION}"
    TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
    echo "1/4  NudgeOS $VERSION"
    curl -fL --retry 3 --progress-bar "$from/NudgeOS.zip" -o "$TMP/NudgeOS.zip"
    [[ "$(shasum -a 256 "$TMP/NudgeOS.zip" | cut -d' ' -f1)" == "$SHA" ]] || { echo "The download is not the file I expected. I stopped."; exit 1; }
    ditto -xk "$TMP/NudgeOS.zip" "$TMP/new"
    echo "2/4  Signing it for this Mac"
    zsh "$TMP/new/sign-local.sh" "$TMP/new/NudgeOS.app" >/dev/null
    echo "3/4  Speech model, 0.7 GB the first time"
    zsh "$TMP/new/get-models.sh"
    local apps="${NUDGEOS_APPS:-}"
    if [[ -z "$apps" ]]; then
        apps=/Applications
        [[ -w "$apps" && ! -d "$HOME/Applications/NudgeOS.app" ]] || apps="$HOME/Applications"
    fi
    mkdir -p "$apps"
    echo "4/4  Putting it in $apps"
    if pkill -f "^$apps/NudgeOS.app/Contents/MacOS/NudgeOS"; then sleep 1; fi
    # The old app goes only when the new one is in place beside it.
    rm -rf "$apps/NudgeOS.new.app"
    ditto "$TMP/new/NudgeOS.app" "$apps/NudgeOS.new.app"
    rm -rf "$apps/NudgeOS.app"
    mv "$apps/NudgeOS.new.app" "$apps/NudgeOS.app"
    [[ -n "${NUDGEOS_APPS:-}" ]] || open "$apps/NudgeOS.app"
    echo "\nReady. Pick who fixes your text: a local model, Claude or Codex.\nThen hold Control+Space and say \"help\"."
}
main "$@"
