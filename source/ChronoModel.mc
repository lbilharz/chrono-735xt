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

const MAX_LAPS = 30;                   // bounded: 128 KB runtime limit
const ROUNDS_ENDLESS = 0;
const MAX_ROUNDS = 50;

const STORAGE_KEY_DURATION = "countdownMs";
const STORAGE_KEY_ROUNDS = "countdownRounds";

// Timing reads System.getTimer(); ticks are never summed, so it cannot drift.
class ChronoModel {

    var mode;
    var running;
    var durationMs;
    var rounds;         // 0 = endless
    var roundIndex;     // current round, 1-based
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

    // ---- State ----------------------------------------------------------

    // Elapsed time, pauses excluded.
    function elapsedMs() {
        if (running) {
            return mAccumulated + (System.getTimer() - mStartedAt);
        }
        return mAccumulated;
    }

    // Counting up, or time left.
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

    // ---- Laps -----------------------------------------------------------

    function addLap() {
        if (mode != MODE_STOPWATCH || !running) {
            return;
        }
        if (laps.size() >= MAX_LAPS) {
            laps = laps.slice(1, laps.size());
        }
        laps.add(elapsedMs());
    }

    // Length of one lap, not the split.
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

    // ---- Settings -------------------------------------------------------

    // Pure: the settings view edits a copy and commits on close.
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

    // One flash write per commit, never per keypress.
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

    // ---- Run ------------------------------------------------------------

    // Call per tick. true = countdown finished for good.
    function poll() {
        if (mode != MODE_COUNTDOWN || !running || finished) {
            return false;
        }
        var elapsed = elapsedMs();
        if (elapsed < durationMs) {
            return false;
        }

        if (rounds == ROUNDS_ENDLESS || roundIndex < rounds) {
            // Carry the overshoot so rounds do not accumulate drift.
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

    // No TONE_* symbols in this device's API, so vibration only.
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

    // ---- Storage --------------------------------------------------------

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
