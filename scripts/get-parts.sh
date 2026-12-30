#!/bin/zsh
# Downloads what NudgeOS is built from, each at a fixed version and checked before use. About 3.6 GB, once.
# Usage: scripts/get-parts.sh [--no-models]
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -m)" == arm64 ]] || { echo "NudgeOS needs a Mac with an Apple chip."; exit 1; }
CACHE="${NUDGEOS_CACHE:-$HOME/Library/Caches/nudgeos}"; SUPPORT="$HOME/Library/Application Support"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$CACHE"

get() { # url, where to, sha256
    if [[ -f "$2" ]] && [[ "$(shasum -a 256 "$2" | cut -d' ' -f1)" == "$3" ]]; then echo "have  ${2:t}"; return; fi
    echo "get   ${2:t}"; mkdir -p "${2:h}"
    curl -fL --retry 3 --progress-bar "$1" -o "$2.part"
    [[ "$(shasum -a 256 "$2.part" | cut -d' ' -f1)" == "$3" ]] || { rm -f "$2.part"; echo "${2:t} is not the file I expected. I stopped."; exit 1; }
    mv "$2.part" "$2"
}

# Blood 0.0.26 and the speech engine, with Hex's own installer, which checks both.
HEX="$CACHE/hex"; HEX_AT=1c32f66b4bdf9c78a4ca453ecaa7aa9b30f87df4
if [[ ! -x "$HEX/.toolchain/live-c816a996a/bin/blood" || ! -d "$HEX/libs/hex_host/vendor/transcribe/lib" ]]; then
    [[ -d "$HEX/.git" ]] || git init -q "$HEX"
    git -C "$HEX" fetch -q --depth 1 https://github.com/anomalyco/hex.git $HEX_AT
    git -C "$HEX" checkout -q --force $HEX_AT
    BLOOD_HEX_SKIP_WGPU=1 bash "$HEX/scripts/install-toolchain.sh"
fi
mkdir -p vendor/transcribe; cp -R "$HEX/libs/hex_host/vendor/transcribe/." vendor/transcribe/

# The helper that runs the local writing model.
if [[ ! -x "$CACHE/llama/llama-server" ]]; then
    get https://github.com/ggml-org/llama.cpp/releases/download/b13368/llama-b13368-bin-macos-arm64.tar.gz "$TMP/llama.tgz" 615d610946ca893197d29d6fe4fced29db4a65aafc06c6883617902cdf8b066c
    mkdir -p "$CACHE/llama"; tar xzf "$TMP/llama.tgz" -C "$CACHE/llama" --strip-components 1
fi

# Counts AI usage from files already on the Mac.
if [[ ! -x "$CACHE/ccusage/ccusage" ]]; then
    get https://registry.npmjs.org/@ccusage/ccusage-darwin-arm64/-/ccusage-darwin-arm64-20.1.7.tgz "$TMP/ccusage.tgz" bb5e954866cba91170a3781c9308ed9980c4107e67cf068d27988e3ec2ff1ebe
    tar xzf "$TMP/ccusage.tgz" -C "$TMP"; mkdir -p "$CACHE/ccusage"
    cp "$TMP/package/bin/ccusage" "$TMP/package/LICENSE" "$CACHE/ccusage/"; chmod 755 "$CACHE/ccusage/ccusage"
fi

if [[ "${1:-}" != --no-models ]]; then
    get https://huggingface.co/handy-computer/parakeet-unified-en-0.6b-gguf/resolve/7e948f21b7bdbac698d3318db9d350f1096f3b6c/parakeet-unified-en-0.6b-Q8_0.gguf \
        "$SUPPORT/hex/models/parakeet-unified-en-0.6b-Q8_0.gguf" 4b50b6dd862bf6e346929aaf4f5eaacec003bfa3f56462d6c874b41ef2f38795
    get https://huggingface.co/unsloth/Qwen3.5-4B-GGUF/resolve/e87f176479d0855a907a41277aca2f8ee7a09523/Qwen3.5-4B-Q4_K_M.gguf \
        "$SUPPORT/NudgeOS/models/writer.gguf" 00fe7986ff5f6b463e62455821146049db6f9313603938a70800d1fb69ef11a4
fi
echo "Ready. Next: scripts/build.sh"
