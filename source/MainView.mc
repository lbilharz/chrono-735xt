using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Timer;
using Toybox.System;
using Toybox.Activity;
using Toybox.Sensor;

const TICK_MS = 100;

// Kept in step with manifest.xml by hand: the API cannot read it back.
const APP_VERSION = "1.10.0";
const BATTERY_LOW = 20;

// A line is only usable where this much of the width is on screen.
const ROW_MIN_WIDTH = 66;

const HEADER_FONT = Graphics.FONT_XTINY;
const HINT_FONT = Graphics.FONT_XTINY;

// Icons are drawn, not typed: the API has no icon font, and "^" and "v" from
// the text font sit at different heights.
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

    // Layout, computed once from screen size and font heights.
    hidden var mW;
    hidden var mYHeader;
    hidden var mYTime;
    hidden var mYSub;
    hidden var mYHint1;
    hidden var mYHint2;
    hidden var mTimeMaxW;
    hidden var mSubMaxW;
    hidden var mStatusLeft;
    hidden var mStatusRight;
    hidden var mHintLeft;
    hidden var mHintRight;
    hidden var mBattW;
    hidden var mBattH;
    hidden var mHeartW;
    hidden var mIconW;
    hidden var mIconH;
    hidden var mIconGap;

    // Loaded once: loadResource would otherwise run several times per frame.
    hidden var mTxtChrono;
    hidden var mTxtTimer;
    hidden var mTxtInterval;
    hidden var mTxtAbout;
    hidden var mTxtName;
    hidden var mTxtLicense;
    hidden var mHintNavAbout;
    hidden var mHintNavWidget;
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

    function initialize(model) {
        View.initialize();
        mModel = model;
        mTimer = new Timer.Timer();
        mTicking = false;

        mTxtChrono = WatchUi.loadResource(Rez.Strings.ModeStopwatch);
        mTxtTimer = WatchUi.loadResource(Rez.Strings.ModeTimer);
        mTxtInterval = WatchUi.loadResource(Rez.Strings.ModeInterval);
        mTxtAbout = WatchUi.loadResource(Rez.Strings.ModeAbout);
        mTxtName = WatchUi.loadResource(Rez.Strings.AppName);
        mTxtLicense = WatchUi.loadResource(Rez.Strings.LabelLicense);
        mHintNavAbout = WatchUi.loadResource(Rez.Strings.HintNavAbout);
        mHintNavWidget = WatchUi.loadResource(Rez.Strings.HintNavWidget);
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

    // ---- Layout ---------------------------------------------------------

    // A stack from both ends: header under the top edge, two hint lines above
    // the bottom one, the time under the header, the subline in what is left.
    function onLayout(dc) {
        mW = dc.getWidth();
        var h = dc.getHeight();
        var margin = h * 4 / 100;
        var gap = h * 2 / 100;

        var headerH = dc.getFontHeight(HEADER_FONT);
        var hintH = dc.getFontHeight(HINT_FONT);
        var timeH = dc.getFontHeight(Graphics.FONT_NUMBER_HOT);

        mYHeader = Layout.fitRow(dc, margin + headerH / 2, headerH, ROW_MIN_WIDTH, 1);
        mYTime = mYHeader + headerH / 2 + gap + timeH / 2;
        mYHint2 = Layout.fitRow(dc, h - margin - hintH / 2, hintH, ROW_MIN_WIDTH, -1);
        mYHint1 = mYHint2 - hintH - 1;
        mYSub = ((mYTime + timeH / 2) + (mYHint1 - hintH / 2)) / 2;

        mTimeMaxW = Layout.widthFor(dc, mYTime, timeH);
        mSubMaxW = Layout.widthFor(dc, mYSub, dc.getFontHeight(Graphics.FONT_LARGE));

        // Sized off the header font so the row stays one visual line.
        mBattH = headerH * 2 / 3;
        mBattW = mBattH * 2 - 2;
        mHeartW = mBattH + 1;
        var statusInset = Layout.inset(dc, mYHeader - mBattH / 2);
        mStatusLeft = statusInset + Layout.pad(dc);
        mStatusRight = mW - statusInset - Layout.pad(dc);

        mIconW = hintH / 2 + 2;
        mIconH = hintH / 2;
        mIconGap = hintH / 3;
        // Both hint lines use the lower, narrower edge, so neither shifts.
        mHintLeft = Layout.left(dc, mYHint2 + hintH / 3);
        mHintRight = Layout.right(dc, mYHint2 + hintH / 3);
    }

    // The widget base view pushes the full view onto the same model.
    function model() {
        return mModel;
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
        if (mModel.mode == MODE_ABOUT) {
            return;
        }
        mModel.startStop();
        syncTicker();
        WatchUi.requestUpdate();
    }

    // UP: page between the modes, like paging between activities.
    function onSwitchMode() {
        if (mModel.switchMode()) {
            syncTicker();
            WatchUi.requestUpdate();
        }
    }

    // DOWN: whatever fits the mode - laps here, settings there.
    function onOpenDetail() {
        if (mModel.mode == MODE_ABOUT) {
            openAbout();
            return;
        }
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

    // What DOWN offers on the About page. Only the app fills this in; the
    // widget never reaches that page, since the carousel keeps UP.
    hidden function openAbout() {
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
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        drawStatus(dc);
        if (mModel.mode == MODE_ABOUT) {
            drawAbout(dc);
            drawHints(dc, mHintLeft);
            return;
        }
        // Hints align to the time so they stay put when the text changes.
        var left = drawTime(dc);
        drawSubline(dc);
        drawHints(dc, left);
    }

    // Header: heart rate left, mode centered, battery right.
    hidden function drawStatus(dc) {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(mW / 2, mYHeader, HEADER_FONT, modeName(mModel.mode),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        drawHeartRate(dc, mStatusLeft, mYHeader);
        drawBattery(dc, mStatusRight, mYHeader);
    }

    hidden function modeName(mode) {
        if (mode == MODE_STOPWATCH) {
            return mTxtChrono;
        }
        if (mode == MODE_TIMER) {
            return mTxtTimer;
        }
        return (mode == MODE_INTERVAL) ? mTxtInterval : mTxtAbout;
    }

    // Name and version where the clock usually sits.
    hidden function drawAbout(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(mW / 2, mYTime, Graphics.FONT_MEDIUM, mTxtName,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(mW / 2, mYSub, Graphics.FONT_XTINY,
            APP_VERSION + "   " + mTxtLicense,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Grey heart while the sensor has no reading.
    hidden function drawHeartRate(dc, left, centerY) {
        var rate = heartRate();
        var lobe = mHeartW / 3;

        dc.setColor(rate != null ? Graphics.COLOR_RED : Graphics.COLOR_DK_GRAY,
            Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(left + lobe, centerY - lobe / 2, lobe);
        dc.fillCircle(left + mHeartW - lobe, centerY - lobe / 2, lobe);
        dc.fillPolygon([
            [left, centerY],
            [left + mHeartW / 2, centerY + mHeartW / 2],
            [left + mHeartW, centerY]
        ]);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + mHeartW + 3, centerY, HEADER_FONT,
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
        var nub = mBattH / 4;
        var left = right - mBattW - nub;
        var top = centerY - mBattH / 2;

        dc.setColor(percent <= BATTERY_LOW ? Graphics.COLOR_RED : Graphics.COLOR_LT_GRAY,
            Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(left, top, mBattW, mBattH);
        dc.fillRectangle(left + mBattW, centerY - mBattH / 4, nub, mBattH / 2);

        var wall = mBattH / 4;
        var fill = ((mBattW - 2 * wall) * percent / 100).toNumber();
        if (fill > 0) {
            dc.fillRectangle(left + wall, top + wall, fill, mBattH - 2 * wall);
        }
    }

    // Returns the left edge of the time, which the hint lines align to.
    hidden function drawTime(dc) {
        var text = TimeFormat.ms(mModel.displayMs());
        var font = TimeFormat.fittingFont(dc, text, mTimeMaxW);
        dc.setColor(timeColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(mW / 2, mYTime, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        return (mW - dc.getTextWidthInPixels(text, font)) / 2;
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

    hidden function drawSubline(dc) {
        var text = null;
        var color = Graphics.COLOR_LT_GRAY;
        var candidates = [
            Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL
        ];

        if (mModel.finished()) {
            text = mTxtDone;
            color = Graphics.COLOR_RED;
        } else if (mModel.mode == MODE_INTERVAL) {
            text = phaseText();
            color = (mModel.phase() == PHASE_WORK)
                ? Graphics.COLOR_WHITE : Graphics.COLOR_YELLOW;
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
        dc.drawText(mW / 2, mYSub, TimeFormat.fitFont(dc, text, mSubMaxW, candidates),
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
    hidden function drawHints(dc, left) {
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
            var idle = idleHints() as Lang.Array;
            icon1 = idle[0];
            text1 = idle[1];
            icon2 = idle[2];
            text2 = idle[3];
        } else {
            icon1 = ICON_PLAY;
            text1 = mModel.finished() ? mHintRestart : mHintResume;
            icon2 = ICON_BACK;
            text2 = mHintKeyReset;
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);

        // Keep a long word off the rounded edge.
        var width = lineWidth(dc, text1);
        if (text2 != null) {
            var second = lineWidth(dc, text2);
            if (second > width) {
                width = second;
            }
        }
        // The time is centred, so on a round screen its left edge can sit
        // outside the chord down here.
        if (left < mHintLeft) {
            left = mHintLeft;
        }
        if (left + width > mHintRight) {
            left = mHintRight - width;
        }

        drawHintLine(dc, left, mYHint1, text1, icon1);
        if (text2 != null) {
            drawHintLine(dc, left, mYHint2, text2, icon2);
        }
    }

    // Where UP and DOWN lead while nothing runs. The widget overrides this:
    // there the carousel owns both buttons.
    hidden function idleHints() as Lang.Array {
        if (mModel.mode == MODE_ABOUT) {
            return [ ICON_UP, nextModeName(), ICON_DOWN, mHintNavWidget ];
        }
        return [
            ICON_UP, nextModeName(), ICON_DOWN,
            (mModel.mode == MODE_STOPWATCH) ? mHintNavLaps : mHintNavSettings
        ];
    }

    hidden function nextModeName() {
        var next = (mModel.mode + 1) % MODE_COUNT;
        if (next == MODE_STOPWATCH) {
            return mHintNavChrono;
        }
        if (next == MODE_TIMER) {
            return mHintNavTimer;
        }
        return (next == MODE_INTERVAL) ? mHintNavInterval : mHintNavAbout;
    }

    hidden function lineWidth(dc, text) {
        return mIconW + mIconGap + dc.getTextWidthInPixels(text, HINT_FONT);
    }

    hidden function drawHintLine(dc, left, centerY, text, icon) {
        drawIcon(dc, left, centerY, icon);
        dc.drawText(left + mIconW + mIconGap, centerY, HINT_FONT, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // One box for every icon, so the lines line up.
    hidden function drawIcon(dc, left, centerY, icon) {
        var half = mIconH / 2;
        var right = left + mIconW;
        var middle = left + mIconW / 2;
        var bar = (mIconW + 1) / 4;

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
            dc.fillRectangle(left + 1, centerY - half, bar, mIconH);
            dc.fillRectangle(right - 1 - bar, centerY - half, bar, mIconH);
        } else if (icon == ICON_BACK) {
            // Left arrow: the button's curved hook is mush at this size.
            dc.fillPolygon([
                [left, centerY], [middle, centerY - half], [middle, centerY + half]
            ]);
            dc.fillRectangle(middle, centerY - bar / 2, mIconW - mIconW / 2, bar);
        }
    }
}
