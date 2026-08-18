using Toybox.System;
using Toybox.Math;

// Screen geometry, so nothing is tuned to one device.
//
// A round and a semi-round display are the same circle: diameter = width,
// centre at (w/2, h/2), the semi-round one clipped top and bottom. One chord
// formula covers both, and a rectangle has no inset at all.
module Layout {

    var mCircle = null;

    // Pixels hidden on each side at row y.
    function inset(dc, y) {
        if (mCircle == null) {
            mCircle = (System.getDeviceSettings().screenShape
                != System.SCREEN_SHAPE_RECTANGLE);
        }
        if (!mCircle) {
            return 0;
        }
        var radius = dc.getWidth() / 2.0;
        var dy = dc.getHeight() / 2.0 - y;
        var square = radius * radius - dy * dy;
        if (square <= 0) {
            return dc.getWidth() / 2;
        }
        return (radius - Math.sqrt(square)).toNumber();
    }

    // Room for a line of text: the narrower of its two edges decides. A third
    // of the font height, not half, because glyphs stop short of both.
    function widthFor(dc, centerY, fontHeight) {
        var d = fontHeight / 3;
        var above = inset(dc, centerY - d);
        var below = inset(dc, centerY + d);
        return dc.getWidth() - 2 * ((above > below) ? above : below);
    }

    // Slide a line towards the middle until the edge leaves it enough width.
    // On a full circle the top and bottom rows are nearly all bezel, while a
    // semi-round screen is cut off before that and never moves.
    function fitRow(dc, y, fontHeight, percent, direction) {
        var need = dc.getWidth() * percent / 100;
        var limit = dc.getHeight() / 2;
        for (var i = 0; i < limit; i++) {
            if (widthFor(dc, y, fontHeight) >= need) {
                return y;
            }
            y += direction;
        }
        return y;
    }

    function pad(dc) {
        return dc.getWidth() * 2 / 100;
    }

    function left(dc, y) {
        return inset(dc, y) + pad(dc);
    }

    function right(dc, y) {
        return dc.getWidth() - inset(dc, y) - pad(dc);
    }

    // A margin in percent, pushed further in where the round edge demands it.
    function leftAt(dc, y, percent) {
        var margin = dc.getWidth() * percent / 100;
        var edge = left(dc, y);
        return (edge > margin) ? edge : margin;
    }

    function rightAt(dc, y, percent) {
        var margin = dc.getWidth() * percent / 100;
        var edge = right(dc, y);
        return (edge < margin) ? edge : margin;
    }
}
