#!/usr/bin/env bash
# Build the app, or --widget for the widget variant. --release optimizes.
set -euo pipefail
cd "$(dirname "$0")"

source ./sdk.env

APP_NAME="chrono"
JUNGLE="monkey.jungle"
EXTRA=()

for arg in "$@"; do
    case "$arg" in
        --widget)
            APP_NAME="chrono-widget"
            JUNGLE="widget.jungle"
            ;;
        --release)
            EXTRA+=(-r)
            echo "release build"
            ;;
    esac
done

OUT="bin/${APP_NAME}.prg"

mkdir -p bin
"$SDK_BIN/monkeyc" \
    -f "$JUNGLE" \
    -d "$DEVICE" \
    -o "$OUT" \
    -y "$DEVELOPER_KEY" \
    -w \
    ${EXTRA[@]+"${EXTRA[@]}"}

# File size is not the memory limit. What counts is peak runtime use
# (131072 bytes here), shown in the simulator under File > View Memory.
echo "-> $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
