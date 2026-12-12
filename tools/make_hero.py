#!/usr/bin/env python3
"""Draw the 1440x720 hero images the Connect IQ store asks for.

The watch capture is scaled by a whole number with nearest-neighbour, so the
pixels stay pixels instead of turning to mush, and the screen's own palette is
the only one used: black, white, amber, and the two greys.

    python3 tools/make_hero.py          # -> docs/hero-app.png, docs/hero-widget.png
"""

import os
from PIL import Image, ImageDraw, ImageFont

W, H = 1440, 720
BLACK = (0, 0, 0)
WHITE = (255, 255, 255)
AMBER = (255, 170, 0)
LT_GRAY = (170, 170, 170)
DK_GRAY = (85, 85, 85)

SCALE = 3                 # 215x180 -> 645x540
MARGIN = 80
TEXT_LEFT = 96

FONTS = [
    "/System/Library/Fonts/HelveticaNeue.ttc",
    "/System/Library/Fonts/Helvetica.ttc",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
]
BOLD = [
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
]

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def font(size, bold=False):
    for path in (BOLD if bold else FONTS):
        if not os.path.exists(path):
            continue
        try:
            if path.endswith(".ttc"):
                return ImageFont.truetype(path, size, index=1 if bold else 0)
            return ImageFont.truetype(path, size)
        except OSError:
            continue
    return ImageFont.load_default()


def width_of(draw, text, f):
    box = draw.textbbox((0, 0), text, font=f)
    return box[2] - box[0]


def fitted(draw, text, size, limit, bold=False):
    """Shrink until the line fits the text column. No line gets to overflow."""
    while size > 12:
        f = font(size, bold)
        if width_of(draw, text, f) <= limit:
            return f
        size -= 2
    return font(size, bold)


def screen(path):
    """The capture at SCALE, with the display's true outline around it.

    The 735XT is a circle clipped top and bottom - diameter = width, centre in
    the middle - so the arc is drawn from that circle and whatever falls
    outside the capture is simply cropped away.
    """
    shot = Image.open(os.path.join(ROOT, path)).convert("RGB")
    w, h = shot.size
    big = shot.resize((w * SCALE, h * SCALE), Image.NEAREST)
    radius = big.width / 2
    cy = big.height / 2
    pen = ImageDraw.Draw(big)
    pen.ellipse([0, cy - radius, big.width - 1, cy + radius],
                outline=DK_GRAY, width=2)
    # Close the silhouette along the two flat edges, or the arcs just stop.
    half = (radius ** 2 - cy ** 2) ** 0.5
    for y in (1, big.height - 2):
        pen.line([radius - half, y, radius + half, y], fill=DK_GRAY, width=2)
    return big


def hero(shot_path, eyebrow, headline, tail, footer, out):
    canvas = Image.new("RGB", (W, H), BLACK)
    draw = ImageDraw.Draw(canvas)

    art = screen(shot_path)
    art_x = W - art.width - MARGIN
    canvas.paste(art, (art_x, (H - art.height) // 2))

    column = art_x - TEXT_LEFT - MARGIN
    f_eyebrow = fitted(draw, eyebrow, 40, column, bold=True)
    f_head = fitted(draw, headline, 86, column, bold=True)
    f_tail = fitted(draw, tail, 86, column, bold=True)
    f_foot = fitted(draw, footer, 36, column)

    head_h = draw.textbbox((0, 0), headline, font=f_head)[3]
    tail_h = draw.textbbox((0, 0), tail, font=f_tail)[3]
    block = head_h + tail_h + 24
    y = (H - block) // 2

    draw.text((TEXT_LEFT, y - 78), eyebrow, font=f_eyebrow, fill=AMBER)
    draw.text((TEXT_LEFT, y), headline, font=f_head, fill=WHITE)
    draw.text((TEXT_LEFT, y + head_h + 24), tail, font=f_tail, fill=LT_GRAY)
    draw.text((TEXT_LEFT, y + block + 56), footer, font=f_foot, fill=DK_GRAY)

    path = os.path.join(ROOT, out)
    canvas.save(path)
    print("-> %s (%d x %d, %d bytes)"
          % (out, canvas.width, canvas.height, os.path.getsize(path)))


if __name__ == "__main__":
    hero("docs/screen-widget.png",
         "CHRONO WIDGET", "Two presses", "from the watch face.",
         "Forerunner 735XT   ·   asks for no permissions",
         "docs/hero-widget.png")

    hero("docs/screen-chrono.png",
         "CHRONO", "Three timers,", "one button.",
         "Stopwatch   ·   Countdown   ·   Intervals",
         "docs/hero-app.png")
