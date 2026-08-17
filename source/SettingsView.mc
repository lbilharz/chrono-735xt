using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

const FIELD_MINUTES = 0;
const FIELD_SECONDS = 1;
const FIELD_ROUNDS = 2;
const FIELD_COUNT = 3;

const STEP_MINUTES = 1;
const STEP_SECONDS = 5;    // 5er-Raster: 6:20 in vier Druecken statt zwanzig
const STEP_ROUNDS = 1;

const MAX_MINUTES = 60;
const MAX_SECONDS = 55;

// Dauer und Durchgaenge auf einem Schirm. Die Dauer ist in Minuten und
// Sekunden getrennt - damit ist jeder Wert in wenigen Druecken erreichbar,
// ohne dass die Schrittweite von der Haltedauer abhaengt.
// Gespeichert wird beim Schliessen, also ein Flash-Write statt einer pro Druck.
class SettingsView extends AdjustView {

    hidden var mModel;
    hidden var mMinutes;
    hidden var mSeconds;
    hidden var mRounds;
    hidden var mField;

    hidden var mTxtTitle;
    hidden var mTxtRounds;
    hidden var mTxtEndless;
    hidden var mTxtHint;

    function initialize(model) {
        AdjustView.initialize();
        mModel = model;
        mMinutes = model.durationMs / 60000;
        mSeconds = (model.durationMs % 60000) / 1000;
        mRounds = model.rounds;
        mField = FIELD_MINUTES;

        mTxtTitle = WatchUi.loadResource(Rez.Strings.MenuTitle);
        mTxtRounds = WatchUi.loadResource(Rez.Strings.MenuRounds);
        mTxtEndless = WatchUi.loadResource(Rez.Strings.LabelEndless);
        mTxtHint = WatchUi.loadResource(Rez.Strings.HintField);
    }

    // ---- Eingaben ------------------------------------------------------

    function stepSize() {
        if (mField == FIELD_MINUTES) {
            return STEP_MINUTES;
        }
        if (mField == FIELD_SECONDS) {
            return STEP_SECONDS;
        }
        return STEP_ROUNDS;
    }

    function applyDelta(delta) {
        if (mField == FIELD_MINUTES) {
            mMinutes = clamp(mMinutes + delta, 0, MAX_MINUTES);
        } else if (mField == FIELD_SECONDS) {
            mSeconds = clamp(mSeconds + delta, 0, MAX_SECONDS);
        } else {
            mRounds = mModel.nextRounds(mRounds, delta);
        }
    }

    function onSelectPressed() {
        mField = (mField + 1) % FIELD_COUNT;
        WatchUi.requestUpdate();
    }

    // Neue Werte heissen neuer Durchlauf - ein laufender Stand wird verworfen.
    function onBackPressed() {
        mModel.reset();
        mModel.setDuration(mMinutes * 60000 + mSeconds * 1000);
        mModel.setRounds(mRounds);
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }

    hidden function clamp(value, low, high) {
        if (value < low) {
            return low;
        }
        if (value > high) {
            return high;
        }
        return value;
    }

    // ---- Darstellung ---------------------------------------------------

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 3 / 100, Graphics.FONT_TINY, mTxtTitle,
            Graphics.TEXT_JUSTIFY_CENTER);

        drawDuration(dc, w, h * 40 / 100);
        drawRounds(dc, w, h * 71 / 100);

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 87 / 100, Graphics.FONT_TINY, mTxtHint,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Die Dauer bleibt als ganze Zeit stehen, markiert wird nur der Teil, der
    // gerade am Zug ist - lesbarer als zwei getrennte Zahlenfelder.
    hidden function drawDuration(dc, w, centerY) {
        var minutes = mMinutes.format("%d");
        var seconds = mSeconds.format("%02d");
        var font = TimeFormat.fitFont(dc, minutes + ":" + seconds, w - 24, [
            Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD, Graphics.FONT_LARGE
        ]);

        var wMinutes = dc.getTextWidthInPixels(minutes, font);
        var wSep = dc.getTextWidthInPixels(":", font);
        var wSeconds = dc.getTextWidthInPixels(seconds, font);
        var left = (w - (wMinutes + wSep + wSeconds)) / 2;
        var height = dc.getFontHeight(font);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, centerY, font, minutes,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(left + wMinutes, centerY, font, ":",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(left + wMinutes + wSep, centerY, font, seconds,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        var barY = centerY + height / 2 - 2;
        if (mField == FIELD_MINUTES) {
            dc.fillRectangle(left, barY, wMinutes, 4);
        } else if (mField == FIELD_SECONDS) {
            dc.fillRectangle(left + wMinutes + wSep, barY, wSeconds, 4);
        }
    }

    hidden function drawRounds(dc, w, centerY) {
        var value = (mRounds == ROUNDS_ENDLESS) ? mTxtEndless : mRounds.format("%d");
        var height = dc.getFontHeight(Graphics.FONT_MEDIUM) + 8;
        var textColor = Graphics.COLOR_WHITE;

        if (mField == FIELD_ROUNDS) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
            dc.fillRectangle(w * 4 / 100, centerY - height / 2, w * 92 / 100, height);
            textColor = Graphics.COLOR_BLACK;
        }

        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 9 / 100, centerY, Graphics.FONT_MEDIUM, mTxtRounds,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w * 91 / 100, centerY, Graphics.FONT_MEDIUM, value,
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
