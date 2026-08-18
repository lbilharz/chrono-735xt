using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Timer;
using Toybox.System;
using Toybox.Activity;

const TICK_MS = 100;

// Vertikale Aufteilung auf 180 px, gemessen im Simulator:
// Kopf 19, Zeit 59 (FONT_NUMBER_HOT), Unterzeile bis 47, zwei Hinweiszeilen
// a 19 - unten bleiben rund 7 px Luft.
const Y_HEADER = 12;   // Mitte der Kopfzeile
const Y_TIME = 54;
const Y_SUB = 110;

// Rand fuer die Statuszeile. Oben ist das Display gerundet, deshalb nicht
// weiter aussen als hier.
const STATUS_LEFT = 22;
const STATUS_RIGHT = 193;
const BATTERY_W = 17;
const BATTERY_H = 10;
const BATTERY_LOW = 20;
const Y_HINT1 = 143;   // Mitte der Zeile, nicht Oberkante
const Y_HINT2 = 163;

// Symbole werden gezeichnet, nicht gesetzt: die API hat keine Icon-Schrift,
// und Zeichen wie "^" und "v" aus der Textschrift sitzen unterschiedlich hoch
// und wirken unterschiedlich gross.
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

    // Strings einmal laden statt bei jedem onUpdate - loadResource geht sonst
    // mehrfach pro Frame gegen den Ressourcenspeicher.
    hidden var mTxtStopwatch;
    hidden var mTxtCountdown;
    hidden var mTxtLap;
    hidden var mTxtDone;
    hidden var mHintNavCountdown;
    hidden var mHintNavStopwatch;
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

        mTxtStopwatch = WatchUi.loadResource(Rez.Strings.ModeStopwatch);
        mTxtCountdown = WatchUi.loadResource(Rez.Strings.ModeCountdown);
        mTxtLap = WatchUi.loadResource(Rez.Strings.LabelLap);
        mTxtDone = WatchUi.loadResource(Rez.Strings.LabelDone);
        mHintNavCountdown = WatchUi.loadResource(Rez.Strings.HintNavCountdown);
        mHintNavStopwatch = WatchUi.loadResource(Rez.Strings.HintNavStopwatch);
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

    // ---- Eingaben (vom Delegate) --------------------------------------

    function onStartStop() {
        mModel.startStop();
        syncTicker();
        WatchUi.requestUpdate();
    }

    // HOCH: Seitenwechsel zwischen den beiden Modi, wie zwischen Aktivitaeten.
    function onSwitchMode() {
        if (mModel.switchMode()) {
            syncTicker();
            WatchUi.requestUpdate();
        }
    }

    // RUNTER: was zum Modus passt - Runden bei der Stoppuhr, sonst die
    // Countdown-Einstellungen.
    function onOpenDetail() {
        if (mModel.mode == MODE_STOPWATCH) {
            var view = new LapsView(mModel);
            WatchUi.pushView(view, new LapsDelegate(view), WatchUi.SLIDE_UP);
            return;
        }
        if (mModel.running) {
            return;   // waehrend des Laufs nichts verstellen
        }
        var view = new SettingsView(mModel);
        WatchUi.pushView(view, new AdjustDelegate(view), WatchUi.SLIDE_UP);
    }

    // ZURUECK: laufend -> Runde, gestoppt -> Reset, im Ruhezustand -> beenden.
    function onBackPressed() {
        if (mModel.running) {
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

    // ---- Ticker --------------------------------------------------------

    hidden function syncTicker() {
        if (mModel.running) {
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
        if (mModel.poll()) {
            stopTicker();
        }
        WatchUi.requestUpdate();
    }

    // ---- Darstellung ---------------------------------------------------

    function onUpdate(dc) {
        var w = dc.getWidth();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        drawStatus(dc, w);
        // Die Hinweise richten sich an der Zeit aus, damit sie beim Wechsel
        // des Textes nicht hin und her springen.
        var left = drawTime(dc, w);
        drawSubline(dc, w);
        drawHints(dc, w, left);
    }

    // Kopfzeile: Herzfrequenz links, Modus mittig, Akku rechts.
    hidden function drawStatus(dc, w) {
        var text = (mModel.mode == MODE_STOPWATCH) ? mTxtStopwatch : mTxtCountdown;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_HEADER, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        drawHeartRate(dc, STATUS_LEFT, Y_HEADER);
        drawBattery(dc, STATUS_RIGHT, Y_HEADER);
    }

    // Ausserhalb einer Aktivitaet liefert die Uhr nur dann einen Wert, wenn der
    // Sensor gerade misst - sonst bleibt die Ecke leer.
    hidden function drawHeartRate(dc, left, centerY) {
        var info = Activity.getActivityInfo();
        var rate = (info != null) ? info.currentHeartRate : null;
        if (rate == null) {
            return;
        }

        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(left + 3, centerY - 2, 3);
        dc.fillCircle(left + 8, centerY - 2, 3);
        dc.fillPolygon([
            [left, centerY - 1], [left + 5, centerY + 5], [left + 11, centerY - 1]
        ]);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left + 15, centerY, Graphics.FONT_XTINY, rate.format("%d"),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    hidden function drawBattery(dc, right, centerY) {
        var percent = System.getSystemStats().battery;
        var left = right - BATTERY_W - 2;
        var top = centerY - BATTERY_H / 2;

        dc.setColor(percent <= BATTERY_LOW ? Graphics.COLOR_RED : Graphics.COLOR_LT_GRAY,
            Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(left, top, BATTERY_W, BATTERY_H);
        dc.fillRectangle(left + BATTERY_W, centerY - 2, 2, 4);

        var fill = ((BATTERY_W - 4) * percent / 100).toNumber();
        if (fill > 0) {
            dc.fillRectangle(left + 2, top + 2, fill, BATTERY_H - 4);
        }
    }

    // Liefert die linke Kante der Zeit als Bezug fuer die Hinweiszeilen.
    hidden function drawTime(dc, w) {
        var text = TimeFormat.ms(mModel.displayMs());
        var font = TimeFormat.fittingFont(dc, text, w);
        dc.setColor(timeColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_TIME, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        return (w - dc.getTextWidthInPixels(text, font)) / 2;
    }

    hidden function timeColor() {
        if (mModel.finished) {
            return Graphics.COLOR_RED;
        }
        if (mModel.running || mModel.isIdle()) {
            return Graphics.COLOR_WHITE;
        }
        return Graphics.COLOR_YELLOW;   // pausiert
    }

    hidden function drawSubline(dc, w) {
        var text = null;
        var color = Graphics.COLOR_LT_GRAY;
        var candidates = null;

        if (mModel.finished) {
            text = mTxtDone;
            color = Graphics.COLOR_RED;
            candidates = [
                Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL
            ];
        } else if (mModel.mode == MODE_COUNTDOWN) {
            // Der Durchgangszaehler ist kurz - hier passt die Zahlenschrift.
            text = roundsText();
            color = Graphics.COLOR_WHITE;
            candidates = [
                Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD, Graphics.FONT_LARGE
            ];
        } else {
            var lap = mModel.lastLapMs();
            if (lap != null) {
                text = mTxtLap
                    + " " + mModel.laps.size().format("%d")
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

    // "2/5" spricht fuer sich - ein Wort davor kostet nur Platz.
    // Bei einem einzelnen Durchgang bleibt die Zeile leer.
    hidden function roundsText() {
        if (mModel.rounds == ROUNDS_ENDLESS) {
            return mModel.roundIndex.format("%d");
        }
        if (mModel.rounds > 1) {
            return mModel.roundIndex.format("%d") + "/" + mModel.rounds.format("%d");
        }
        return null;
    }

    // Zwei Zeilen wie in den System-Ansichten der Uhr: Symbol fuer die Taste,
    // dahinter das Wort. Im Ruhezustand steht dort, wohin HOCH und RUNTER
    // fuehren, sonst was START und ZURUECK gerade tun.
    hidden function drawHints(dc, w, left) {
        var text1;
        var text2 = null;
        var icon1;
        var icon2 = ICON_NONE;

        if (mModel.running) {
            icon1 = ICON_PAUSE;
            text1 = mHintPause;
            if (mModel.mode == MODE_STOPWATCH) {
                icon2 = ICON_BACK;
                text2 = mHintKeyLap;
            }
        } else if (mModel.isIdle()) {
            icon1 = ICON_UP;
            icon2 = ICON_DOWN;
            if (mModel.mode == MODE_STOPWATCH) {
                text1 = mHintNavCountdown;
                text2 = mHintNavLaps;
            } else {
                text1 = mHintNavStopwatch;
                text2 = mHintNavSettings;
            }
        } else {
            icon1 = ICON_PLAY;
            text1 = mModel.finished ? mHintRestart : mHintResume;
            icon2 = ICON_BACK;
            text2 = mHintKeyReset;
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);

        // Rechts nicht ueber den Rand laufen lassen, falls ein Wort lang ist.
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

    hidden function lineWidth(dc, text) {
        return ICON_W + ICON_GAP + dc.getTextWidthInPixels(text, Graphics.FONT_XTINY);
    }

    hidden function drawHintLine(dc, left, centerY, text, icon) {
        drawIcon(dc, left, centerY, icon);
        dc.drawText(left + ICON_W + ICON_GAP, centerY, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Alle Symbole sitzen in derselben Box, damit die Zeilen gleich aussehen.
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
            // Pfeil nach links: Spitze plus Schaft, bei 11 px lesbarer als der
            // gebogene Haken der Tastenbeschriftung.
            dc.fillPolygon([
                [left, centerY], [left + 5, centerY - half], [left + 5, centerY + half]
            ]);
            dc.fillRectangle(left + 5, centerY - 1, ICON_W - 5, 3);
        }
    }
}
