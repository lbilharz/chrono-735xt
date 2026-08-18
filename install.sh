#!/usr/bin/env bash
# Sideload a release build. Needs the watch mounted under /Volumes,
# which requires a clip cable with data lines.
set -euo pipefail
cd "$(dirname "$0")"

./build.sh --release

APP_NAME="chrono"
PRG="bin/${APP_NAME}.prg"

TARGET=""
for vol in /Volumes/*; do
    if [[ -d "$vol/GARMIN/APPS" ]]; then
        TARGET="$vol/GARMIN/APPS"
        break
    fi
done

if [[ -z "$TARGET" ]]; then
    echo "no watch found under /Volumes (looked for */GARMIN/APPS)" >&2
    exit 1
fi

cp "$PRG" "$TARGET/"
echo "-> $TARGET/$(basename "$PRG")"
echo "eject, unplug, then start it from Activities/Apps"
