#!/usr/bin/env bash
# Redraw the store QR. The URL is fixed, so the code is generated once at build
# time and committed - there is no QR encoder on the watch, and none is needed.
set -euo pipefail
cd "$(dirname "$0")/.."

URL="https://apps.garmin.com/apps/497be98e-42f6-4bc6-a0c2-0a9a9c76f0ed"
OUT="widget-res/drawables/store_qr.png"

# -s 3: three pixels per module, the smallest that still scans off a 215x180
# MIP screen. -m 3: quiet zone, without which no reader locks on.
qrencode -o "$OUT" -s 3 -m 3 -l L --foreground=000000 --background=FFFFFF "$URL"
# qrencode writes a palette image with transparency, which the resource
# compiler does not want. Flatten it to plain RGB.
python3 -c "from PIL import Image; Image.open('$OUT').convert('RGB').save('$OUT')"

echo "-> $OUT  $(sips -g pixelWidth -g pixelHeight "$OUT" | tail -2 | tr -d ' \n')"
