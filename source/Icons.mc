using Toybox.Graphics;

// The API has no icon font, and "^" and "v" from the text font sit at
// different heights, so every glyph is drawn. One box for all of them, so
// stacked lines align.
enum {
    ICON_NONE,
    ICON_UP,
    ICON_DOWN,
    ICON_PLAY,
    ICON_PAUSE,
    ICON_BACK
}

module Icons {

    function width(fontHeight) {
        return fontHeight / 2 + 2;
    }

    function height(fontHeight) {
        return fontHeight / 2;
    }

    function gap(fontHeight) {
        return fontHeight / 3;
    }

    function draw(dc, left, centerY, icon, w, h) {
        var half = h / 2;
        var right = left + w;
        var middle = left + w / 2;
        var bar = (w + 1) / 4;

        if (icon == ICON_UP) {
            dc.fillPolygon([
                [left, centerY + half], [middle, centerY - half], [right, centerY + half]
            ]);
        } else if (icon == ICON_DOWN) {
            dc.fillPolygon([
                [left, centerY - half], [middle, centerY + half], [right, centerY - half]
            ]);
        } else if (icon == ICON_PLAY) {
            dc.fillPolygon([
                [left + 1, centerY - half], [right - 1, centerY], [left + 1, centerY + half]
            ]);
        } else if (icon == ICON_PAUSE) {
            dc.fillRectangle(left + 1, centerY - half, bar, h);
            dc.fillRectangle(right - 1 - bar, centerY - half, bar, h);
        } else if (icon == ICON_BACK) {
            // Left arrow: the button's curved hook is mush at this size.
            dc.fillPolygon([
                [left, centerY], [left + w / 2, centerY - half], [left + w / 2, centerY + half]
            ]);
            dc.fillRectangle(left + w / 2, centerY - bar / 2, w - w / 2, bar);
        }
    }
}
