using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Timer;
using Toybox.System;
using Toybox.Activity;
using Toybox.Sensor;

const TICK_MS = 100;

// Vertical layout for 180 px, from font heights measured in the simulator:
// header 19, time 59, subline up to 47, two hint lines of 19.
const Y_HEADER = 16;   // line center
const Y_TIME = 57;
const Y_SUB = 110;

// The display is a circle clipped top and bottom: at the header line only
// x 30..185 is visible, so the status row stays well inside that.
const STATUS_LEFT = 38;
const STATUS_RIGHT = 177;
const BATTERY_W = 22;
const BATTERY_H = 12;
const HEART_W = 13;
const BATTERY_LOW = 20;
const Y_HINT1 = 143;   // line center, not top
const Y_HINT2 = 163;

// Icons are drawn, not typed: the API has no icon font, and "^" and "v" from
// the text font sit at different heights.
const ICON_W = 11;
const ICON_H = 9;
const ICON_GAP = 6;

enum {
    ICON_NONE,
    ICON_UP,
    ICON_DOWN,
    ICON_PLAY,
    ICON_PAUSE,
    ICON_BACK
}

class MainView extends WatchUi.View {

    hidden var mModel;
    hidden var mTimer;
    hidden var mTicking;

    // Loaded once: loadResource would otherwise run several times per frame.
    hidden var mTxtChrono;
    hidden var mTxtTimer;
    hidden var mTxtInterval;
    hidden var mTxtLap;
    hidden var mTxtWork;
    hidden var mTxtRest;
    hidden var mTxtDone;
    hidden var mHintNavChrono;
    hidden var mHintNavTimer;
    hidden var mHintNavInterval;
    hidden var mHintNavLaps;
    hidden var mHintNavSettings;
    hidden var mHintPause;
    hidden var mHintResume;
    hidden var mHintKeyLap;
    hidden var mHintKeyReset;
    hidden var mHintRestart;

    function initialize() {
        View.initialize();
        mModel = new ChronoModel();
        mTimer = new Timer.Timer();
        mTicking = false;

        mTxtChrono = WatchUi.loadResource(Rez.Strings.ModeStopwatch);
        mTxtTimer = WatchUi.loadResource(Rez.Strings.ModeTimer);
        mTxtInterval = WatchUi.loadResource(Rez.Strings.ModeInterval);
        mTxtLap = WatchUi.loadResource(Rez.Strings.LabelLap);
        mTxtWork = WatchUi.loadResource(Rez.Strings.LabelWork);
        mTxtRest = WatchUi.loadResource(Rez.Strings.LabelRest);
        mTxtDone = WatchUi.loadResource(Rez.Strings.LabelDone);
        mHintNavChrono = WatchUi.loadResource(Rez.Strings.HintNavChrono);
        mHintNavTimer = WatchUi.loadResource(Rez.Strings.HintNavTimer);
        mHintNavInterval = WatchUi.loadResource(Rez.Strings.HintNavInterval);
        mHintNavLaps = WatchUi.loadResource(Rez.Strings.HintNavLaps);
        mHintNavSettings = WatchUi.loadResource(Rez.Strings.HintNavSettings);
        mHintPause = WatchUi.loadResource(Rez.Strings.HintPause);
        mHintResume = WatchUi.loadResource(Rez.Strings.HintResume);
        mHintKeyLap = WatchUi.loadResource(Rez.Strings.HintKeyLap);
        mHintKeyReset = WatchUi.loadResource(Rez.Strings.HintKeyReset);
        mHintRestart = WatchUi.loadResource(Rez.Strings.HintRestart);
    }

    function onShow() {
        syncTicker();
        WatchUi.requestUpdate();
    }

    function onHide() {
        stopTicker();
    }

    // ---- Input (from the delegate) ---------------------------------------

    function onStartStop() {
        mModel.startStop();
        syncTicker();
        WatchUi.requestUpdate();
    }

    // UP: page between the two modes, like paging between activities.
    function onSwitchMode() {
        if (mModel.switchMode()) {
            syncTicker();
            WatchUi.requestUpdate();
        }
    }

    // DOWN: whatever fits the mode - laps here, settings there.
    function onOpenDetail() {
        if (mModel.mode == MODE_STOPWATCH) {
            var view = new LapsView(mModel);
            WatchUi.pushView(view, new LapsDelegate(view), WatchUi.SLIDE_UP);
            return;
        }
        if (mModel.running()) {
            return;   // no edits while running
        }
        var view = new SettingsView(mModel);
        WatchUi.pushView(view, new AdjustDelegate(view), WatchUi.SLIDE_UP);
    }

    // BACK: running -> lap, stopped -> reset, idle -> exit.
    function onBackPressed() {
        if (mModel.running()) {
            if (mModel.mode == MODE_STOPWATCH) {
                mModel.addLap();
                WatchUi.requestUpdate();
            }
            return true;
        }
        if (!mModel.isIdle()) {
            mModel.reset();
            stopTicker();
            WatchUi.requestUpdate();
            return true;
        }
        return false;
    }

    // ---- Ticker ---------------------------------------------------------

    hidden function syncTicker() {
        if (mModel.anyRunning()) {
            startTicker();
        } else {
            stopTicker();
        }
    }

    hidden function startTicker() {
        if (!mTicking) {
            mTimer.start(method(:onTick), TICK_MS, true);
            mTicking = true;
        }
    }

    hidden function stopTicker() {
        if (mTicking) {
            mTimer.stop();
            mTicking = false;
        }
    }

    function onTick() {
        mModel.poll();
        syncTicker();
        WatchUi.requestUpdate();
    }

    // ---- Drawing --------------------------------------------------------

    function onUpdate(dc) {
        var w = dc.getWidth();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        drawStatus(dc, w);
        // Hints align to the time so they stay put when the text changes.
        var left = drawTime(dc, w);
        drawSubline(dc, w);
        drawHints(dc, w, left);
    }

    // Header: heart rate left, mode centered, battery right.
    hidden function drawStatus(dc, w) {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_HEADER, Graphics.FONT_XTINY, modeName(mModel.mode),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        drawHeartRate(dc, STATUS_LEFT, Y_HEADER);
        drawBattery(dc, STATUS_RIGHT, Y_HEADER);
    }

    hidden function modeName(mode) {
        if (mode == MODE_STOPWATCH) {
            return mTxtChrono;
        }
        return (mode == MODE_TIMER) ? mTxtTimer : mTxtInterval;
    }

    // Empty corner while the sensor has no reading.
    hidden function drawHeartRate(dc, left, centerY) {
        var rate = heartRate();

        dc.setColor(rate != null ? Graphics.COLOR_RED : Graphics.COLOR_DK_GRAY,
            Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(left + 4, centerY - 2, 4);
        dc.fillCircle(left + 9, centerY - 2, 4);
        dc.fillPolygon([
            [left, centerY], [left + 6, centerY + 6], [left + HEART_W, centerY]
        ]);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + HEART_W + 3, centerY, Graphics.FONT_XTINY,
            rate != null ? rate.format("%d") : "--",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    hidden function heartRate() {
        var sensor = Sensor.getInfo();
        if (sensor != null && sensor.heartRate != null) {
            return sensor.heartRate;
        }
        var activity = Activity.getActivityInfo();
        return (activity != null) ? activity.currentHeartRate : null;
    }

    hidden function drawBattery(dc, right, centerY) {
        var percent = System.getSystemStats().battery;
        var left = right - BATTERY_W - 3;
        var top = centerY - BATTERY_H / 2;

        dc.setColor(percent <= BATTERY_LOW ? Graphics.COLOR_RED : Graphics.COLOR_LT_GRAY,
            Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(left, top, BATTERY_W, BATTERY_H);
        dc.fillRectangle(left + BATTERY_W, centerY - 3, 3, 6);

        var fill = ((BATTERY_W - 6) * percent / 100).toNumber();
        if (fill > 0) {
            dc.fillRectangle(left + 3, top + 3, fill, BATTERY_H - 6);
        }
    }

    // Returns the left edge of the time, which the hint lines align to.
    hidden function drawTime(dc, w) {
        var text = TimeFormat.ms(mModel.displayMs());
        var font = TimeFormat.fittingFont(dc, text, w);
        dc.setColor(timeColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_TIME, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        return (w - dc.getTextWidthInPixels(text, font)) / 2;
    }

    hidden function timeColor() {
        if (mModel.finished()) {
            return Graphics.COLOR_RED;
        }
        if (mModel.running() || mModel.isIdle()) {
            return Graphics.COLOR_WHITE;
        }
        return Graphics.COLOR_YELLOW;   // paused
    }

    hidden function drawSubline(dc, w) {
        var text = null;
        var color = Graphics.COLOR_LT_GRAY;
        var candidates = null;

        if (mModel.finished()) {
            text = mTxtDone;
            color = Graphics.COLOR_RED;
            candidates = [
                Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL
            ];
        } else if (mModel.mode == MODE_INTERVAL) {
            text = phaseText();
            color = (mModel.phase() == PHASE_WORK)
                ? Graphics.COLOR_WHITE : Graphics.COLOR_YELLOW;
            candidates = [
                Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL
            ];
        } else if (mModel.mode == MODE_STOPWATCH) {
            var lap = mModel.lastLapMs();
            if (lap != null) {
                text = mTxtLap
                    + " " + mModel.laps().size().format("%d")
                    + "   " + TimeFormat.ms(lap);
                candidates = [
                    Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_XTINY
                ];
            }
        }

        if (text == null) {
            return;
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_SUB, TimeFormat.fitFont(dc, text, w - 16, candidates),
            text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Phase plus counter, e.g. "WORK 2/5". Endless drops the total.
    hidden function phaseText() {
        var label = (mModel.phase() == PHASE_WORK) ? mTxtWork : mTxtRest;
        var count = mModel.roundIndex().format("%d");
        if (mModel.rounds == ROUNDS_ENDLESS) {
            return label + "  " + count;
        }
        return label + "  " + count + "/" + mModel.rounds.format("%d");
    }

    // Two lines like the system views: button icon, then the word. Idle shows
    // where UP and DOWN lead, otherwise what START and BACK currently do.
    hidden function drawHints(dc, w, left) {
        var text1;
        var text2 = null;
        var icon1;
        var icon2 = ICON_NONE;

        if (mModel.running()) {
            icon1 = ICON_PAUSE;
            text1 = mHintPause;
            if (mModel.mode == MODE_STOPWATCH) {
                icon2 = ICON_BACK;
                text2 = mHintKeyLap;
            }
        } else if (mModel.isIdle()) {
            icon1 = ICON_UP;
            icon2 = ICON_DOWN;
            text1 = nextModeName();
            text2 = (mModel.mode == MODE_STOPWATCH) ? mHintNavLaps : mHintNavSettings;
        } else {
            icon1 = ICON_PLAY;
            text1 = mModel.finished() ? mHintRestart : mHintResume;
            icon2 = ICON_BACK;
            text2 = mHintKeyReset;
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);

        // Keep a long word off the right edge.
        var width = lineWidth(dc, text1);
        if (text2 != null) {
            var second = lineWidth(dc, text2);
            if (second > width) {
                width = second;
            }
        }
        if (left + width > w - 10) {
            left = w - 10 - width;
        }

        drawHintLine(dc, left, Y_HINT1, text1, icon1);
        if (text2 != null) {
            drawHintLine(dc, left, Y_HINT2, text2, icon2);
        }
    }

    hidden function nextModeName() {
        var next = (mModel.mode + 1) % MODE_COUNT;
        if (next == MODE_STOPWATCH) {
            return mHintNavChrono;
        }
        return (next == MODE_TIMER) ? mHintNavTimer : mHintNavInterval;
    }

    hidden function lineWidth(dc, text) {
        return ICON_W + ICON_GAP + dc.getTextWidthInPixels(text, Graphics.FONT_XTINY);
    }

    hidden function drawHintLine(dc, left, centerY, text, icon) {
        drawIcon(dc, left, centerY, icon);
        dc.drawText(left + ICON_W + ICON_GAP, centerY, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // One box for every icon, so the lines line up.
    hidden function drawIcon(dc, left, centerY, icon) {
        var half = ICON_H / 2;
        var right = left + ICON_W;
        var middle = left + ICON_W / 2;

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
            dc.fillRectangle(left + 1, centerY - half, 3, ICON_H);
            dc.fillRectangle(left + 7, centerY - half, 3, ICON_H);
        } else if (icon == ICON_BACK) {
            // Left arrow: the button's curved hook is mush at 11 px.
            dc.fillPolygon([
                [left, centerY], [left + 5, centerY - half], [left + 5, centerY + half]
            ]);
            dc.fillRectangle(left + 5, centerY - 1, ICON_W - 5, 3);
        }
    }
}
