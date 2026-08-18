using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

const STEP_MINUTES = 1;
const STEP_SECONDS = 5;    // 6:20 in four presses, not twenty
const MAX_MINUTES = 60;
const MAX_SECONDS = 55;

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
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 4 / 100, Graphics.FONT_TINY, mTxtTitle,
            Graphics.TEXT_JUSTIFY_CENTER);

        if (mInterval) {
            drawTimeRow(dc, w, 58, mTxtWork, mWork, activePart(0));
            drawTimeRow(dc, w, 94, mTxtRest, mRest, activePart(2));
            drawRoundsRow(dc, w, 130);
        } else {
            drawTimeRow(dc, w, 90, mTxtWork, mWork, activePart(0));
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 88 / 100, Graphics.FONT_XTINY, mTxtHint,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function activePart(rowFirstField) {
        if (mField == rowFirstField) {
            return PART_MINUTES;
        }
        return (mField == rowFirstField + 1) ? PART_SECONDS : PART_NONE;
    }

    // Label left, m:ss right, with a bar under the part being edited.
    hidden function drawTimeRow(dc, w, centerY, label, value as Lang.Array<Lang.Number>, part) {
        var minutes = value[0].format("%d");
        var seconds = value[1].format("%02d");
        var font = Graphics.FONT_MEDIUM;
        var right = w * 91 / 100;

        var wMinutes = dc.getTextWidthInPixels(minutes, font);
        var wSep = dc.getTextWidthInPixels(":", font);
        var wSeconds = dc.getTextWidthInPixels(seconds, font);
        var left = right - (wMinutes + wSep + wSeconds);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 9 / 100, centerY, font, label,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, centerY, font, minutes + ":" + seconds,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        var barY = centerY + dc.getFontHeight(font) / 2 - 1;
        if (part == PART_MINUTES) {
            dc.fillRectangle(left, barY, wMinutes, 3);
        } else if (part == PART_SECONDS) {
            dc.fillRectangle(left + wMinutes + wSep, barY, wSeconds, 3);
        }
    }

    hidden function drawRoundsRow(dc, w, centerY) {
        var value = (mRounds == ROUNDS_ENDLESS) ? mTxtEndless : mRounds.format("%d");
        var font = Graphics.FONT_MEDIUM;
        var right = w * 91 / 100;
        var width = dc.getTextWidthInPixels(value, font);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 9 / 100, centerY, font, mTxtRounds,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(right, centerY, font, value,
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        if (mField == 4) {
            dc.fillRectangle(right - width, centerY + dc.getFontHeight(font) / 2 - 1,
                width, 3);
        }
    }
}
