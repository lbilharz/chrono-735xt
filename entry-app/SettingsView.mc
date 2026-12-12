using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

const STEP_MINUTES = 1;
const STEP_SECONDS = 5;    // 6:20 in four presses, not twenty
const MAX_MINUTES = 60;
const MAX_SECONDS = 55;

const ROW_FONT = Graphics.FONT_MEDIUM;

const PART_NONE = 0;
const PART_MINUTES = 1;
const PART_SECONDS = 2;

// Settings for the timer (one duration) or the interval (work, rest, rounds).
// START walks the fields, including minutes and seconds separately, so no
// value depends on how long a button is held.
// Saved on close: one flash write instead of one per keypress.
class SettingsView extends AdjustView {

    hidden var mModel;
    hidden var mInterval;
    hidden var mField;
    hidden var mFieldCount;

    // [minutes, seconds] per row
    hidden var mWork as Lang.Array<Lang.Number> = [0, 0];
    hidden var mRest as Lang.Array<Lang.Number> = [0, 0];
    hidden var mRounds;

    hidden var mTxtTitle;
    hidden var mTxtWork;
    hidden var mTxtRest;
    hidden var mTxtRounds;
    hidden var mTxtEndless;
    hidden var mTxtHint;

    // Row geometry, computed once.
    hidden var mYTitle;
    hidden var mYHint;
    hidden var mRowStep;
    hidden var mRowMid;
    hidden var mBar;

    function initialize(model) {
        AdjustView.initialize();
        mModel = model;
        mInterval = (model.mode == MODE_INTERVAL);

        var first = mInterval ? model.workMs : model.timerMs;
        mWork = [first / 60000, (first % 60000) / 1000];
        mRest = [model.restMs / 60000, (model.restMs % 60000) / 1000];
        mRounds = model.rounds;
        mField = 0;
        mFieldCount = mInterval ? 5 : 2;

        mTxtTitle = WatchUi.loadResource(Rez.Strings.MenuTitle);
        mTxtWork = WatchUi.loadResource(
            mInterval ? Rez.Strings.MenuWork : Rez.Strings.MenuDuration);
        mTxtRest = WatchUi.loadResource(Rez.Strings.MenuRest);
        mTxtRounds = WatchUi.loadResource(Rez.Strings.MenuRounds);
        mTxtEndless = WatchUi.loadResource(Rez.Strings.LabelEndless);
        mTxtHint = WatchUi.loadResource(Rez.Strings.HintField);
    }

    // Rows spaced by their own font, centred just below the middle so the
    // title and the hint keep their air.
    function onLayout(dc) {
        var h = dc.getHeight();
        var rowH = dc.getFontHeight(ROW_FONT);
        mYTitle = h * 4 / 100;
        mYHint = h * 88 / 100;
        mRowStep = rowH * 3 / 2;
        mRowMid = h * 52 / 100;
        mBar = rowH / 8;
    }

    // ---- Input ----------------------------------------------------------

    function stepSize() {
        if (mField == 4) {
            return 1;                       // rounds
        }
        return (mField % 2 == 0) ? STEP_MINUTES : STEP_SECONDS;
    }

    function applyDelta(delta) {
        if (mField == 4) {
            mRounds = mModel.nextRounds(mRounds, delta);
            return;
        }
        var row = ((mField < 2) ? mWork : mRest) as Lang.Array<Lang.Number>;
        var part = mField % 2;
        var limit = (part == 0) ? MAX_MINUTES : MAX_SECONDS;
        var next = row[part] + delta;
        row[part] = (next < 0) ? 0 : ((next > limit) ? limit : next);
    }

    function onSelectPressed() {
        mField = (mField + 1) % mFieldCount;
        WatchUi.requestUpdate();
    }

    // New values mean a fresh run, so any current state is dropped.
    function onBackPressed() {
        mModel.reset();
        var first = mWork[0] * 60000 + mWork[1] * 1000;
        if (mInterval) {
            mModel.setInterval(first, mRest[0] * 60000 + mRest[1] * 1000, mRounds);
        } else {
            mModel.setTimer(first);
        }
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }

    // ---- Drawing --------------------------------------------------------

    function onUpdate(dc) {
        var w = dc.getWidth();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, mYTitle, Graphics.FONT_TINY, mTxtTitle,
            Graphics.TEXT_JUSTIFY_CENTER);

        if (mInterval) {
            drawTimeRow(dc, mRowMid - mRowStep, mTxtWork, mWork, activePart(0));
            drawTimeRow(dc, mRowMid, mTxtRest, mRest, activePart(2));
            drawRoundsRow(dc, mRowMid + mRowStep);
        } else {
            drawTimeRow(dc, mRowMid, mTxtWork, mWork, activePart(0));
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, mYHint, Graphics.FONT_XTINY, mTxtHint,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function activePart(rowFirstField) {
        if (mField == rowFirstField) {
            return PART_MINUTES;
        }
        return (mField == rowFirstField + 1) ? PART_SECONDS : PART_NONE;
    }

    // Label left, m:ss right, with a bar under the part being edited.
    hidden function drawTimeRow(dc, centerY, label, value as Lang.Array<Lang.Number>, part) {
        var minutes = value[0].format("%d");
        var seconds = value[1].format("%02d");
        var right = Layout.rightAt(dc, centerY, 91);

        var wMinutes = dc.getTextWidthInPixels(minutes, ROW_FONT);
        var wSep = dc.getTextWidthInPixels(":", ROW_FONT);
        var wSeconds = dc.getTextWidthInPixels(seconds, ROW_FONT);
        var left = right - (wMinutes + wSep + wSeconds);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(Layout.leftAt(dc, centerY, 9), centerY, ROW_FONT, label,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, centerY, ROW_FONT, minutes + ":" + seconds,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        var barY = centerY + dc.getFontHeight(ROW_FONT) / 2 - 1;
        if (part == PART_MINUTES) {
            dc.fillRectangle(left, barY, wMinutes, mBar);
        } else if (part == PART_SECONDS) {
            dc.fillRectangle(left + wMinutes + wSep, barY, wSeconds, mBar);
        }
    }

    hidden function drawRoundsRow(dc, centerY) {
        var value = (mRounds == ROUNDS_ENDLESS) ? mTxtEndless : mRounds.format("%d");
        var right = Layout.rightAt(dc, centerY, 91);
        var width = dc.getTextWidthInPixels(value, ROW_FONT);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(Layout.leftAt(dc, centerY, 9), centerY, ROW_FONT, mTxtRounds,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(right, centerY, ROW_FONT, value,
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        if (mField == 4) {
            dc.fillRectangle(right - width, centerY + dc.getFontHeight(ROW_FONT) / 2 - 1,
                width, mBar);
        }
    }
}
