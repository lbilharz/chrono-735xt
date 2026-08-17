using Toybox.System;
using Toybox.Application;
using Toybox.Attention;
using Toybox.Lang;

enum {
    MODE_STOPWATCH,
    MODE_COUNTDOWN
}

const DEFAULT_COUNTDOWN_MS = 180000;   // 3:00
const MIN_COUNTDOWN_MS = 5000;         // 0:05
const MAX_COUNTDOWN_MS = 3600000;      // 60:00

const MAX_LAPS = 30;                   // 128 KB Speicherlimit: Laps begrenzen
const ROUNDS_ENDLESS = 0;
const MAX_ROUNDS = 50;

const STORAGE_KEY_DURATION = "countdownMs";
const STORAGE_KEY_ROUNDS = "countdownRounds";

// Zeitmessung laeuft ueber System.getTimer() (Millisekunden seit Geraetestart).
// Es wird nie ueber Ticks aufsummiert, damit die Anzeige nicht driftet.
class ChronoModel {

    var mode;
    var running;
    var durationMs;
    var rounds;         // 0 = endlos, sonst Anzahl der Durchgaenge
    var roundIndex;     // laufender Durchgang, 1-basiert
    var finished;
    var laps as Lang.Array<Lang.Number>;

    hidden var mStartedAt;
    hidden var mAccumulated;

    function initialize() {
        mode = MODE_STOPWATCH;
        running = false;
        finished = false;
        laps = [];
        roundIndex = 1;
        mStartedAt = 0;
        mAccumulated = 0;
        durationMs = loadDuration();
        rounds = loadRounds();
    }

    // ---- Zustand -------------------------------------------------------

    // Verstrichene Zeit seit Start, Pausen herausgerechnet.
    function elapsedMs() {
        if (running) {
            return mAccumulated + (System.getTimer() - mStartedAt);
        }
        return mAccumulated;
    }

    // Anzuzeigende Zeit: hochzaehlend bzw. Restzeit.
    function displayMs() {
        if (mode == MODE_COUNTDOWN) {
            var rest = durationMs - elapsedMs();
            if (rest < 0) {
                return 0;
            }
            return rest;
        }
        return elapsedMs();
    }

    function isIdle() {
        return !running && mAccumulated == 0 && !finished;
    }

    function startStop() {
        if (running) {
            mAccumulated += System.getTimer() - mStartedAt;
            running = false;
        } else {
            if (finished) {
                reset();
            }
            mStartedAt = System.getTimer();
            running = true;
        }
    }

    function reset() {
        running = false;
        finished = false;
        mStartedAt = 0;
        mAccumulated = 0;
        roundIndex = 1;
        laps = [];
    }

    function setMode(newMode) {
        if (running) {
            return false;
        }
        if (mode != newMode) {
            reset();
            mode = newMode;
        }
        return true;
    }

    function switchMode() {
        return setMode(mode == MODE_STOPWATCH ? MODE_COUNTDOWN : MODE_STOPWATCH);
    }

    // ---- Laps ----------------------------------------------------------

    function addLap() {
        if (mode != MODE_STOPWATCH || !running) {
            return;
        }
        if (laps.size() >= MAX_LAPS) {
            laps = laps.slice(1, laps.size());
        }
        laps.add(elapsedMs());
    }

    // Dauer eines einzelnen Laps (Differenz zum vorherigen).
    function lapDurationAt(index) {
        if (index < 0 || index >= laps.size()) {
            return null;
        }
        if (index == 0) {
            return laps[0];
        }
        return laps[index] - laps[index - 1];
    }

    function lastLapMs() {
        return lapDurationAt(laps.size() - 1);
    }

    // ---- Einstellwerte -------------------------------------------------

    // Reine Rechnung ohne Seiteneffekt - die Einstellansicht arbeitet auf einer
    // Arbeitskopie und uebernimmt erst beim Schliessen.
    function nextRounds(value, delta) {
        var next = value + delta;
        if (next < ROUNDS_ENDLESS) {
            return ROUNDS_ENDLESS;
        }
        if (next > MAX_ROUNDS) {
            return MAX_ROUNDS;
        }
        return next;
    }

    // Ein Flash-Write pro Bestaetigung - nicht pro Tastendruck.
    function setDuration(value) {
        if (value < MIN_COUNTDOWN_MS) {
            value = MIN_COUNTDOWN_MS;
        } else if (value > MAX_COUNTDOWN_MS) {
            value = MAX_COUNTDOWN_MS;
        }
        if (value == durationMs) {
            return;
        }
        durationMs = value;
        finished = false;
        saveDuration();
    }

    function setRounds(value) {
        if (value == rounds) {
            return;
        }
        rounds = value;
        saveRounds();
    }

    // ---- Ablauf --------------------------------------------------------

    // Pro Tick aufrufen: true, wenn der Countdown endgueltig durch ist.
    function poll() {
        if (mode != MODE_COUNTDOWN || !running || finished) {
            return false;
        }
        var elapsed = elapsedMs();
        if (elapsed < durationMs) {
            return false;
        }

        if (rounds == ROUNDS_ENDLESS || roundIndex < rounds) {
            // Ueberhang mitnehmen, damit sich die Runden nicht aufaddieren.
            var overshoot = elapsed - durationMs;
            roundIndex++;
            mAccumulated = 0;
            mStartedAt = System.getTimer() - overshoot;
            vibrate(false);
            return false;
        }

        mAccumulated = durationMs;
        running = false;
        finished = true;
        vibrate(true);
        return true;
    }

    // Toene gibt es auf der 735XT nicht (kein TONE_*-Symbol in der Geraete-API),
    // der Alarm laeuft ausschliesslich ueber Vibration.
    hidden function vibrate(isFinal) {
        if (!(Toybox has :Attention) || !(Attention has :vibrate)) {
            return;
        }
        if (isFinal) {
            Attention.vibrate([
                new Attention.VibeProfile(100, 500),
                new Attention.VibeProfile(0, 200),
                new Attention.VibeProfile(100, 500),
                new Attention.VibeProfile(0, 200),
                new Attention.VibeProfile(100, 500)
            ]);
        } else {
            Attention.vibrate([
                new Attention.VibeProfile(100, 250),
                new Attention.VibeProfile(0, 150),
                new Attention.VibeProfile(100, 250)
            ]);
        }
    }

    // ---- Persistenz ----------------------------------------------------

    hidden function loadDuration() {
        var stored = readValue(STORAGE_KEY_DURATION);
        if (stored != null && stored >= MIN_COUNTDOWN_MS && stored <= MAX_COUNTDOWN_MS) {
            return stored;
        }
        return DEFAULT_COUNTDOWN_MS;
    }

    hidden function loadRounds() {
        var stored = readValue(STORAGE_KEY_ROUNDS);
        if (stored != null && stored >= ROUNDS_ENDLESS && stored <= MAX_ROUNDS) {
            return stored;
        }
        return 1;
    }

    hidden function readValue(key) {
        if (!(Application has :Storage)) {
            return null;
        }
        var stored = Application.Storage.getValue(key);
        if (stored instanceof Lang.Number) {
            return stored;
        }
        return null;
    }

    hidden function saveDuration() {
        if (Application has :Storage) {
            Application.Storage.setValue(STORAGE_KEY_DURATION, durationMs);
        }
    }

    hidden function saveRounds() {
        if (Application has :Storage) {
            Application.Storage.setValue(STORAGE_KEY_ROUNDS, rounds);
        }
    }
}
