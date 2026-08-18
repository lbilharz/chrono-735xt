#!/usr/bin/env bash
# Build the store package (.iq). This is the route onto the watch without a
# data cable: upload it to the developer dashboard, leave it unpublished, then
# open the app's dashboard link on the phone and install from the Connect IQ app.
set -euo pipefail
cd "$(dirname "$0")"

source ./sdk.env

APP_NAME="chrono"
OUT="bin/${APP_NAME}.iq"

mkdir -p bin
"$SDK_BIN/monkeyc" \
    -e \
    -f monkey.jungle \
    -o "$OUT" \
    -y "$DEVELOPER_KEY" \
    -w

echo "-> $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
echo "Upload: https://apps.garmin.com/developer/dashboard"
