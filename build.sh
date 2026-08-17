#!/usr/bin/env bash
# Baut die App fuer die Forerunner 735XT.
#   ./build.sh              -> Debug-Build nach bin/chrono.prg
#   ./build.sh --release    -> Release-Build (optimiert, ohne Debug-Infos)
set -euo pipefail
cd "$(dirname "$0")"

source ./sdk.env

APP_NAME="chrono"
OUT="bin/${APP_NAME}.prg"
EXTRA=()

if [[ "${1:-}" == "--release" ]]; then
    EXTRA+=(-r)
    echo "Release-Build"
fi

mkdir -p bin
"$SDK_BIN/monkeyc" \
    -f monkey.jungle \
    -d "$DEVICE" \
    -o "$OUT" \
    -y "$DEVELOPER_KEY" \
    -w \
    "${EXTRA[@]}"

# Hinweis: die Dateigroesse ist nicht das Speicherlimit. Entscheidend ist der
# Peak-Verbrauch zur Laufzeit (131072 Bytes fuer watch-app auf der fr735xt),
# sichtbar im Simulator unter File > View Memory.
echo "-> $OUT ($(wc -c < "$OUT" | tr -d ' ') Bytes)"
