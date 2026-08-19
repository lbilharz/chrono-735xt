using Toybox.WatchUi;
using Toybox.Graphics;

// The widget is a door, not a second stopwatch. The carousel leaves the base
// view one usable button, so it spends it on the thing the widget exists for:
// opening the app. No clock here on purpose - a second, separate stopwatch
// would only compete with the real one, since app storage is not shared.
class WidgetBaseView extends WatchUi.View {

    hidden var mTxtName;
    hidden var mTxtOpen;
    hidden var mTxtMissing;
    hidden var mFailed;
    hidden var mQr;

    function initialize() {
        View.initialize();
        mFailed = false;
        mTxtName = WatchUi.loadResource(Rez.Strings.AppName);
        mTxtOpen = WatchUi.loadResource(Rez.Strings.HintOpenApp);
        mTxtMissing = WatchUi.loadResource(Rez.Strings.HintAppMissing);
    }

    // Loaded only when it is actually needed, so the happy path never pays
    // for the bitmap.
    function showMissing() {
        mFailed = true;
        if (mQr == null) {
            mQr = WatchUi.loadResource(Rez.Drawables.StoreQr);
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        if (mFailed && mQr != null) {
            drawStoreCode(dc, w, h);
            return;
        }

        // One screen, one device: no font fitting needed, so this file pulls
        // in nothing from the app.
        var nameY = h * 42 / 100;
        dc.drawText(w / 2, nameY, Graphics.FONT_LARGE, mTxtName,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        drawHint(dc, w, h * 68 / 100);
    }

    // The app is missing, so point at the store instead of just saying so.
    // Scanning beats reading a URL off a 215 px screen.
    hidden function drawStoreCode(dc, w, h) {
        var size = mQr.getWidth();
        dc.drawBitmap((w - size) / 2, h * 13 / 100, mQr);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 89 / 100, Graphics.FONT_XTINY, mTxtMissing,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Play glyph plus the word, centred as one block.
    hidden function drawHint(dc, w, centerY) {
        var text = mFailed ? mTxtMissing : mTxtOpen;
        var font = Graphics.FONT_XTINY;
        var iconW = dc.getFontHeight(font) / 2 + 2;
        var half = dc.getFontHeight(font) / 4;
        var gap = dc.getFontHeight(font) / 3;
        var total = iconW + gap + dc.getTextWidthInPixels(text, font);
        var left = (w - total) / 2;

        dc.setColor(mFailed ? Graphics.COLOR_RED : Graphics.COLOR_LT_GRAY,
            Graphics.COLOR_TRANSPARENT);
        if (!mFailed) {
            dc.fillPolygon([
                [left, centerY - half],
                [left + iconW, centerY],
                [left, centerY + half]
            ]);
        }
        dc.drawText(left + iconW + gap, centerY, font, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
