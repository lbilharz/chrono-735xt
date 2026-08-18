#!/usr/bin/env bash
# Build for the Forerunner 735XT. --release drops debug info and optimizes.
set -euo pipefail
cd "$(dirname "$0")"

source ./sdk.env

APP_NAME="chrono"
OUT="bin/${APP_NAME}.prg"
EXTRA=()

if [[ "${1:-}" == "--release" ]]; then
    EXTRA+=(-r)
    echo "release build"
fi

mkdir -p bin
"$SDK_BIN/monkeyc" \
    -f monkey.jungle \
    -d "$DEVICE" \
    -o "$OUT" \
    -y "$DEVELOPER_KEY" \
    -w \
    "${EXTRA[@]}"

# File size is not the memory limit. What counts is peak runtime use
# (131072 bytes here), shown in the simulator under File > View Memory.
echo "-> $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
