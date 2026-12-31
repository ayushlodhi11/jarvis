#!/bin/zsh
# Downloads the speech model, 0.7 GB, once; with --all also the writing model, 2.7 GB. Each is a fixed version and
# checked before use. Usage: scripts/get-models.sh [--all]
set -euo pipefail
SUPPORT="$HOME/Library/Application Support"

get() { # url, where to, sha256
    if [[ -f "$2" ]] && [[ "$(shasum -a 256 "$2" | cut -d' ' -f1)" == "$3" ]]; then echo "have  ${2:t}"; return; fi
    echo "get   ${2:t}"; mkdir -p "${2:h}"
    curl -fL --retry 3 --progress-bar "$1" -o "$2.part"
    [[ "$(shasum -a 256 "$2.part" | cut -d' ' -f1)" == "$3" ]] || { rm -f "$2.part"; echo "${2:t} is not the file I expected. I stopped."; exit 1; }
    mv "$2.part" "$2"
}

get https://huggingface.co/handy-computer/parakeet-unified-en-0.6b-gguf/resolve/7e948f21b7bdbac698d3318db9d350f1096f3b6c/parakeet-unified-en-0.6b-Q8_0.gguf \
    "$SUPPORT/hex/models/parakeet-unified-en-0.6b-Q8_0.gguf" 4b50b6dd862bf6e346929aaf4f5eaacec003bfa3f56462d6c874b41ef2f38795
# The app gets this one itself when you pick "Local model on this Mac". With --all it comes now.
if [[ "${1:-}" == --all ]]; then
    get https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/e87f176479d0855a907a41277aca2f8ee7a09523/Qwen3.5-4B-Q4_K_M.gguf \
        "$SUPPORT/NudgeOS/models/writer.gguf" 00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4
fi
