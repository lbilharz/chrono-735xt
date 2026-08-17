#!/usr/bin/env bash
# Baut das Store-Paket (.iq) fuer den Upload ins Developer Dashboard.
# Das ist der Weg auf die Uhr, wenn kein Datenkabel zur Hand ist:
#   1. bin/chrono.iq bei https://apps.garmin.com/developer/dashboard hochladen
#   2. App unveroeffentlicht lassen (Status "pending")
#   3. Dashboard-Link der App am Handy oeffnen, in der Connect-IQ-App installieren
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

echo "-> $OUT ($(wc -c < "$OUT" | tr -d ' ') Bytes)"
echo "Upload: https://apps.garmin.com/developer/dashboard"
