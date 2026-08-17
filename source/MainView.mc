using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Timer;

const TICK_MS = 100;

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
    hidden var mHintIdleSw;
    hidden var mHintIdleCd;
    hidden var mHintRunning;
    hidden var mHintCounting;
    hidden var mHintPaused;

    function initialize() {
        View.initialize();
        mModel = new ChronoModel();
        mTimer = new Timer.Timer();
        mTicking = false;

        mTxtStopwatch = WatchUi.loadResource(Rez.Strings.ModeStopwatch);
        mTxtCountdown = WatchUi.loadResource(Rez.Strings.ModeCountdown);
        mTxtLap = WatchUi.loadResource(Rez.Strings.LabelLap);
        mTxtDone = WatchUi.loadResource(Rez.Strings.LabelDone);
        mHintIdleSw = WatchUi.loadResource(Rez.Strings.HintIdleSw);
        mHintIdleCd = WatchUi.loadResource(Rez.Strings.HintIdleCd);
        mHintRunning = WatchUi.loadResource(Rez.Strings.HintRunning);
        mHintCounting = WatchUi.loadResource(Rez.Strings.HintCounting);
        mHintPaused = WatchUi.loadResource(Rez.Strings.HintPaused);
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
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        drawHeader(dc, w, h);
        drawTime(dc, w, h);
        drawSubline(dc, w, h);
        drawHint(dc, w, h);
    }

    hidden function drawHeader(dc, w, h) {
        var text = (mModel.mode == MODE_STOPWATCH) ? mTxtStopwatch : mTxtCountdown;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 5 / 100, Graphics.FONT_TINY, text,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function drawTime(dc, w, h) {
        var text = TimeFormat.ms(mModel.displayMs());
        dc.setColor(timeColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 44 / 100, TimeFormat.fittingFont(dc, text, w),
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

    hidden function drawSubline(dc, w, h) {
        var text = null;
        var color = Graphics.COLOR_LT_GRAY;
        // Der Durchgangszaehler ist kurz genug fuer die grosse Schrift.
        var candidates = [
            Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_XTINY
        ];

        if (mModel.finished) {
            text = mTxtDone;
            color = Graphics.COLOR_RED;
        } else if (mModel.mode == MODE_COUNTDOWN) {
            text = roundsText();
            color = Graphics.COLOR_WHITE;
            candidates = [
                Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL
            ];
        } else {
            var lap = mModel.lastLapMs();
            if (lap != null) {
                text = mTxtLap
                    + " " + mModel.laps.size().format("%d")
                    + "   " + TimeFormat.ms(lap);
            }
        }

        if (text == null) {
            return;
        }
        var font = TimeFormat.fitFont(dc, text, w - 16, candidates);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 70 / 100, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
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

    hidden function drawHint(dc, w, h) {
        var text;
        if (mModel.running) {
            text = (mModel.mode == MODE_STOPWATCH) ? mHintRunning : mHintCounting;
        } else if (mModel.isIdle()) {
            text = (mModel.mode == MODE_STOPWATCH) ? mHintIdleSw : mHintIdleCd;
        } else {
            text = mHintPaused;
        }
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 85 / 100, Graphics.FONT_TINY, text,
            Graphics.TEXT_JUSTIFY_CENTER);
    }
}
