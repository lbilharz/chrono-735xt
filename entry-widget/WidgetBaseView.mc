using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

// The stopwatch itself, in the carousel. Two presses from the watch face and
// it runs - which is the whole point, and why START is not spent on anything
// else. The carousel owns UP, DOWN and BACK here, so a held UP is the only way
// deeper, and it leads into the app.
class WidgetBaseView extends MainView {

    hidden var mTxtStart;
    hidden var mTxtStop;
    hidden var mTxtHold;
    hidden var mQr;
    hidden var mDetail;

    function initialize(model) {
        MainView.initialize(model);
        mTxtStart = WatchUi.loadResource(Rez.Strings.HintStart);
        mTxtStop = WatchUi.loadResource(Rez.Strings.HintStop);
        mTxtHold = WatchUi.loadResource(Rez.Strings.HintHoldApp);
    }

    // One button, so one cycle: start, stop, start over. A pause that could be
    // resumed needs a second button, and that is what the app is for.
    function onStartStop() {
        if (!mModel.running() && !mModel.isIdle()) {
            mModel.reset();
        }
        MainView.onStartStop();
        mModel.saveRun();
    }

    // The app is missing: point at the store rather than fail silently.
    function showMissing(detail) {
        mDetail = detail;
        if (mQr == null) {
            mQr = WatchUi.loadResource(Rez.Drawables.StoreQr);
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        if (mQr != null) {
            drawStoreCode(dc);
            return;
        }
        MainView.onUpdate(dc);
    }

    hidden function drawStoreCode(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawBitmap((w - mQr.getWidth()) / 2, h * 13 / 100, mQr);
        var note = (mDetail != null && !mDetail.equals("")) ? mDetail
            : WatchUi.loadResource(Rez.Strings.HintAppMissing);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 89 / 100, Graphics.FONT_XTINY, note,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // START on the first line, the way into the app on the second. Never a
    // lap or a reset: those buttons are not ours here.
    function drawHints(dc, left) {
        var icon = ICON_PLAY;
        var text = mTxtStart;
        if (mModel.running()) {
            icon = ICON_PAUSE;
            text = mTxtStop;
        } else if (!mModel.isIdle()) {
            text = mHintRestart;
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        var width = lineWidth(dc, text);
        var second = lineWidth(dc, mTxtHold);
        if (second > width) {
            width = second;
        }
        if (left < mHintLeft) {
            left = mHintLeft;
        }
        if (left + width > mHintRight) {
            left = mHintRight - width;
        }
        drawHintLine(dc, left, mYHint1, text, icon);
        drawHintLine(dc, left, mYHint2, mTxtHold, ICON_UP);
    }
}
