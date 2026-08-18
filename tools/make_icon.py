#!/usr/bin/env python3
"""Draw the launcher icon at a given size.

One stopwatch, four colours from the fr735xt palette, so the same artwork
works on a 14-colour MIP screen and on AMOLED. Geometry is written for the
40 px original and scaled from there.

    python3 tools/make_icon.py 60 resources-fr265/drawables/launcher_icon.png
"""
import sys
from PIL import Image, ImageDraw

PALETTE = [(0, 0, 0), (255, 255, 255), (255, 85, 0), (170, 170, 170)]
BLACK, WHITE, ORANGE, GREY = 0, 1, 2, 3

BASE = 40.0
CX, CY = 20.0, 22.5
R_OUT, RING = 15.0, 3.0


def draw(size):
    k = size / BASE
    im = Image.new("P", (size, size), BLACK)
    im.putpalette([c for rgb in PALETTE for c in rgb] + [0] * (768 - 12))
    d = ImageDraw.Draw(im)

    def p(x, y):
        return (x * k, y * k)

    def line(x1, y1, x2, y2, colour, width):
        d.line([p(x1, y1), p(x2, y2)], fill=colour, width=max(1, round(width * k)))

    # Crown on top, then the case.
    d.rectangle([p(17, 2), p(23, 7.5)], fill=GREY)
    d.ellipse([p(CX - R_OUT, CY - R_OUT), p(CX + R_OUT, CY + R_OUT)],
              outline=WHITE, width=max(1, round(RING * k)))

    # Ticks at 3, 6 and 9; 12 sits under the hand.
    line(9, CY, 11.5, CY, GREY, 1.5)
    line(28.5, CY, 31, CY, GREY, 1.5)
    line(CX, 31, CX, 33.5, GREY, 1.5)

    # Minute hand up, second hand to about one o'clock.
    line(CX, CY, CX, CY - 11, WHITE, 1.2)
    line(CX, CY, CX + 7, CY - 6.5, ORANGE, 2)
    r = 1.6 * k
    d.ellipse([CX * k - r, CY * k - r, CX * k + r, CY * k + r], fill=ORANGE)
    return im


if __name__ == "__main__":
    size = int(sys.argv[1])
    draw(size).save(sys.argv[2], optimize=True)
    print("-> %s (%d x %d)" % (sys.argv[2], size, size))
