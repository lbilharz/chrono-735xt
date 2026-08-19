#!/usr/bin/env bash
# Build and run in the Connect IQ simulator. --widget runs the widget variant.
set -euo pipefail
cd "$(dirname "$0")"

./build.sh "$@"

source ./sdk.env

APP_NAME="chrono"
for arg in "$@"; do
    if [[ "$arg" == "--widget" ]]; then
        APP_NAME="chrono-widget"
    fi
done
PRG="bin/${APP_NAME}.prg"

if ! pgrep -qf "ConnectIQ.app"; then
    echo "starting simulator ..."
    open -a "$SDK_BIN/ConnectIQ.app"
    # The simulator needs its socket up before monkeydo connects. Six seconds
    # was not always enough.
    sleep 10
fi

"$SDK_BIN/monkeydo" "$PRG" "$DEVICE"
