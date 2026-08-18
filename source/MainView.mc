using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Timer;

const TICK_MS = 100;

// Vertikale Aufteilung auf 180 px, gemessen im Simulator:
// Kopf 19, Zeit 59 (FONT_NUMBER_HOT), Unterzeile bis 47, zwei Hinweiszeilen
// a 19 - unten bleiben rund 7 px Luft.
const Y_HEADER = 1;
const Y_TIME = 52;
const Y_SUB = 108;
const Y_HINT1 = 134;
const Y_HINT2 = 154;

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
    hidden var mHintUpCountdown;
    hidden var mHintUpStopwatch;
    hidden var mHintDownLaps;
    hidden var mHintDownSettings;
    hidden var mHintPause;
    hidden var mHintResume;
    hidden var mHintKeyLap;
    hidden var mHintKeyReset;

    function initialize() {
        View.initialize();
        mModel = new ChronoModel();
        mTimer = new Timer.Timer();
        mTicking = false;

        mTxtStopwatch = WatchUi.loadResource(Rez.Strings.ModeStopwatch);
        mTxtCountdown = WatchUi.loadResource(Rez.Strings.ModeCountdown);
        mTxtLap = WatchUi.loadResource(Rez.Strings.LabelLap);
        mTxtDone = WatchUi.loadResource(Rez.Strings.LabelDone);
        mHintUpCountdown = WatchUi.loadResource(Rez.Strings.HintUpCountdown);
        mHintUpStopwatch = WatchUi.loadResource(Rez.Strings.HintUpStopwatch);
        mHintDownLaps = WatchUi.loadResource(Rez.Strings.HintDownLaps);
        mHintDownSettings = WatchUi.loadResource(Rez.Strings.HintDownSettings);
        mHintPause = WatchUi.loadResource(Rez.Strings.HintPause);
        mHintResume = WatchUi.loadResource(Rez.Strings.HintResume);
        mHintKeyLap = WatchUi.loadResource(Rez.Strings.HintKeyLap);
        mHintKeyReset = WatchUi.loadResource(Rez.Strings.HintKeyReset);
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

        drawHeader(dc, w);
        drawTime(dc, w);
        drawSubline(dc, w);
        drawHints(dc, w);
    }

    hidden function drawHeader(dc, w) {
        var text = (mModel.mode == MODE_STOPWATCH) ? mTxtStopwatch : mTxtCountdown;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_HEADER, Graphics.FONT_TINY, text,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function drawTime(dc, w) {
        var text = TimeFormat.ms(mModel.displayMs());
        dc.setColor(timeColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_TIME, TimeFormat.fittingFont(dc, text, w),
            text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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

    // Zwei Zeilen wie in den System-Ansichten der Uhr. Im Ruhezustand steht
    // dort, wohin HOCH und RUNTER fuehren; laeuft etwas, zeigen sie stattdessen
    // die Tasten, die dann tatsaechlich etwas tun.
    hidden function drawHints(dc, w) {
        var line1;
        var line2 = null;

        if (mModel.running) {
            line1 = mHintPause;
            if (mModel.mode == MODE_STOPWATCH) {
                line2 = mHintKeyLap;
            }
        } else if (mModel.isIdle()) {
            if (mModel.mode == MODE_STOPWATCH) {
                line1 = mHintUpCountdown;
                line2 = mHintDownLaps;
            } else {
                line1 = mHintUpStopwatch;
                line2 = mHintDownSettings;
            }
        } else {
            line1 = mHintResume;
            line2 = mHintKeyReset;
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, Y_HINT1, Graphics.FONT_XTINY, line1,
            Graphics.TEXT_JUSTIFY_CENTER);
        if (line2 != null) {
            dc.drawText(w / 2, Y_HINT2, Graphics.FONT_XTINY, line2,
                Graphics.TEXT_JUSTIFY_CENTER);
        }
    }
}
