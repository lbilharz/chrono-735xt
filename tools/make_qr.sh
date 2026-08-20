#!/usr/bin/env bash
# Redraw the store QR codes. Both URLs are fixed, so the codes are generated
# once at build time and committed - there is no QR encoder on the watch, and
# none is needed. Each variant points at the other one's store page.
set -euo pipefail
cd "$(dirname "$0")/.."

APP_URL="https://apps.garmin.com/apps/497be98e-42f6-4bc6-a0c2-0a9a9c76f0ed"
WIDGET_URL="https://apps.garmin.com/apps/8d634525-28cf-4b96-8a6b-0e88274a17a9"

draw() {
    local url="$1" out="$2"
    # -s 3: three pixels per module, the smallest that still scans off a
    # 215x180 MIP screen. -m 3: quiet zone, without which no reader locks on.
    qrencode -o "$out" -s 3 -m 3 -l L --foreground=000000 --background=FFFFFF "$url"
    # qrencode writes a palette image with transparency, which the resource
    # compiler does not want. Flatten it to plain RGB.
    python3 -c "from PIL import Image; Image.open('$out').convert('RGB').save('$out')"
    echo "-> $out  $(sips -g pixelWidth "$out" | tail -1 | tr -d ' ')"
}

draw "$APP_URL" widget-res/drawables/store_qr.png
draw "$WIDGET_URL" app-res/drawables/widget_qr.png
