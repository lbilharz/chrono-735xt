#!/usr/bin/env bash
# Baut die App und startet sie im Connect-IQ-Simulator.
set -euo pipefail
cd "$(dirname "$0")"

./build.sh "$@"

source ./sdk.env

APP_NAME="chrono"
PRG="bin/${APP_NAME}.prg"

if ! pgrep -qf "ConnectIQ.app"; then
    echo "Simulator wird gestartet ..."
    open -a "$SDK_BIN/ConnectIQ.app"
    # Der Simulator muss seinen Socket offen haben, bevor monkeydo verbindet.
    sleep 6
fi

"$SDK_BIN/monkeydo" "$PRG" "$DEVICE"
