#!/usr/bin/env bash
# Build the store package (.iq), or --widget for the widget variant. Each is
# its own store entry: a manifest holds exactly one application. This is also
# the route onto the watch without a data cable: upload it to the developer dashboard, leave it unpublished, then
# open the app's dashboard link on the phone and install from the Connect IQ app.
set -euo pipefail
cd "$(dirname "$0")"

source ./sdk.env

APP_NAME="chrono"
JUNGLE="monkey.jungle"

if [[ "${1:-}" == "--widget" ]]; then
    APP_NAME="chrono-widget"
    JUNGLE="widget.jungle"
fi

OUT="bin/${APP_NAME}.iq"

mkdir -p bin
"$SDK_BIN/monkeyc" \
    -e \
    -f "$JUNGLE" \
    -o "$OUT" \
    -y "$DEVELOPER_KEY" \
    -w

echo "-> $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
echo "Upload: https://apps.garmin.com/developer/dashboard"
