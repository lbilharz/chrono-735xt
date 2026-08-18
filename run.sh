#!/usr/bin/env bash
# Build and run in the Connect IQ simulator.
set -euo pipefail
cd "$(dirname "$0")"

./build.sh "$@"

source ./sdk.env

APP_NAME="chrono"
PRG="bin/${APP_NAME}.prg"

if ! pgrep -qf "ConnectIQ.app"; then
    echo "starting simulator ..."
    open -a "$SDK_BIN/ConnectIQ.app"
    # The simulator needs its socket up before monkeydo connects.
    sleep 6
fi

"$SDK_BIN/monkeydo" "$PRG" "$DEVICE"
