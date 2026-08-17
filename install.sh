#!/usr/bin/env bash
# Sideload: Release-Build auf die per USB angeschlossene Uhr kopieren.
# Die 735XT muss dafuer als Laufwerk unter /Volumes auftauchen.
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
    echo "Keine Garmin-Uhr unter /Volumes gefunden (gesucht: */GARMIN/APPS)." >&2
    echo "Uhr per USB anschliessen und warten, bis sie als Laufwerk erscheint." >&2
    exit 1
fi

cp "$PRG" "$TARGET/"
echo "-> $TARGET/$(basename "$PRG")"
echo "Uhr auswerfen, USB abziehen, App unter Aktivitaeten/Apps starten."
