using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Timer;

const TICK_MS = 100;

// A flash write takes long enough to be seen, so it must not sit between the
// button and the redraw.
const SAVE_DELAY_MS = 1200;

// The widget's own screen. Deliberately not the app's: a two-line title says
// which of the two you are looking at, and the clock sits a line lower for it.
// It also means no heart rate and no battery here - which costs a sensor read
// on every frame, and a permission on the store entry.
class WidgetView extends WatchUi.View {

    hidden var mRun;
    hidden var mTicker;
    hidden var mTicking;
    hidden var mSaveTimer;
    hidden var mDirty;

    hidden var mTxtName;
    hidden var mTxtKind;
    hidden var mTxtStart;
    hidden var mTxtStop;
    hidden var mTxtAgain;
    hidden var mTxtHold;
    hidden var mQr;
    hidden var mDetail;

    hidden var mYTitle;
    hidden var mYKind;
    hidden var mYTime;
    hidden var mYHint1;
    hidden var mYHint2;
    hidden var mTimeMaxW;
    hidden var mHintLeft;
    hidden var mHintRight;
    hidden var mIconW;
    hidden var mIconH;
    hidden var mIconGap;

    function initialize(run) {
        View.initialize();
        mRun = run;
        mTicker = new Timer.Timer();
        mSaveTimer = new Timer.Timer();
        mTicking = false;
        mDirty = false;
        mTxtName = WatchUi.loadResource(Rez.Strings.ModeStopwatch);
        mTxtKind = WatchUi.loadResource(Rez.Strings.LabelWidget);
        mTxtStart = WatchUi.loadResource(Rez.Strings.HintStart);
        mTxtStop = WatchUi.loadResource(Rez.Strings.HintStop);
        mTxtAgain = WatchUi.loadResource(Rez.Strings.HintRestart);
        mTxtHold = WatchUi.loadResource(Rez.Strings.HintHoldApp);
    }

    // Positions stack from font heights, so the screen size decides.
    function onLayout(dc) {
        var h = dc.getHeight();
        var titleH = dc.getFontHeight(Graphics.FONT_XTINY);
        var timeH = dc.getFontHeight(Graphics.FONT_NUMBER_HOT);
        var gap = h * 2 / 100;

        mYTitle = h * 4 / 100 + titleH / 2;
        mYKind = mYTitle + titleH;
        mYTime = mYKind + titleH / 2 + gap + timeH / 2;
        mYHint2 = h - h * 4 / 100 - titleH / 2;
        mYHint1 = mYHint2 - titleH - 1;

        mTimeMaxW = Layout.widthFor(dc, mYTime, timeH);
        mHintLeft = Layout.left(dc, mYHint2 + titleH / 3);
        mHintRight = Layout.right(dc, mYHint2 + titleH / 3);
        mIconW = Icons.width(titleH);
        mIconH = Icons.height(titleH);
        mIconGap = Icons.gap(titleH);
    }

    function onShow() {
        syncTicker();
        WatchUi.requestUpdate();
    }

    function onHide() {
        stopTicker();
    }

    // ---- Input ----------------------------------------------------------

    function onPress() {
        mRun.press();
        syncTicker();
        saveSoon();
        WatchUi.requestUpdate();
    }

    hidden function saveSoon() {
        mDirty = true;
        mSaveTimer.stop();
        mSaveTimer.start(method(:flush), SAVE_DELAY_MS, false);
    }

    // Nothing to write is the common case when the user pages on, and paging
    // on is exactly when a write would be felt.
    function flush() {
        mSaveTimer.stop();
        if (!mDirty) {
            return;
        }
        mDirty = false;
        mRun.save();
    }

    // The app is missing: point at the store rather than fail silently.
    function showMissing(detail) {
        mDetail = detail;
        if (mQr == null) {
            mQr = WatchUi.loadResource(Rez.Drawables.StoreQr);
        }
        WatchUi.requestUpdate();
    }

    // ---- Ticker ---------------------------------------------------------

    hidden function syncTicker() {
        if (mRun.running) {
            if (!mTicking) {
                mTicker.start(method(:onTick), TICK_MS, true);
                mTicking = true;
            }
        } else {
            stopTicker();
        }
    }

    hidden function stopTicker() {
        if (mTicking) {
            mTicker.stop();
            mTicking = false;
        }
    }

    function onTick() {
        WatchUi.requestUpdate();
    }

    // ---- Drawing --------------------------------------------------------

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        if (mQr != null) {
            drawStoreCode(dc);
            return;
        }

        var w = dc.getWidth();
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, mYTitle, Graphics.FONT_XTINY, mTxtName,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, mYKind, Graphics.FONT_XTINY, mTxtKind,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        drawHints(dc, drawTime(dc, w));
    }

    hidden function drawTime(dc, w) {
        var text = TimeFormat.ms(mRun.elapsedMs());
        var font = TimeFormat.fittingFont(dc, text, mTimeMaxW);
        dc.setColor(mRun.running ? Graphics.COLOR_WHITE : Graphics.COLOR_YELLOW,
            Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, mYTime, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        return (w - dc.getTextWidthInPixels(text, font)) / 2;
    }

    // START on the first line, the way into the app on the second. Never a lap
    // or a reset: those buttons are the carousel's here, not ours.
    hidden function drawHints(dc, left) {
        var icon = ICON_PLAY;
        var text = mTxtStart;
        if (mRun.running) {
            icon = ICON_PAUSE;
            text = mTxtStop;
        } else if (!mRun.isIdle()) {
            text = mTxtAgain;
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

    hidden function lineWidth(dc, text) {
        return mIconW + mIconGap
            + dc.getTextWidthInPixels(text, Graphics.FONT_XTINY);
    }

    hidden function drawHintLine(dc, left, centerY, text, icon) {
        Icons.draw(dc, left, centerY, icon, mIconW, mIconH);
        dc.drawText(left + mIconW + mIconGap, centerY, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    hidden function drawStoreCode(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.drawBitmap((w - mQr.getWidth()) / 2, h * 13 / 100, mQr);
        var note = (mDetail != null && !mDetail.equals("")) ? mDetail
            : WatchUi.loadResource(Rez.Strings.HintAppMissing);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 89 / 100, Graphics.FONT_XTINY, note,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
