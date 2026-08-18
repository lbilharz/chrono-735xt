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

// One of these per mode, so paging between them keeps both alive.
class RunState {

    var running;
    var finished;
    var roundIndex;     // current round, 1-based
    var laps as Lang.Array<Lang.Number> = [];

    hidden var mStartedAt;
    hidden var mAccumulated;

    function initialize() {
        reset();
    }

    function reset() {
        running = false;
        finished = false;
        roundIndex = 1;
        laps = [];
        mStartedAt = 0;
        mAccumulated = 0;
    }

    // Elapsed time, pauses excluded.
    function elapsedMs() {
        if (running) {
            return mAccumulated + (System.getTimer() - mStartedAt);
        }
        return mAccumulated;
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

    function stopAt(elapsed) {
        mAccumulated = elapsed;
        running = false;
    }

    function restartWith(overshoot) {
        mAccumulated = 0;
        mStartedAt = System.getTimer() - overshoot;
    }
}

// Timing reads System.getTimer(); ticks are never summed, so it cannot drift.
class ChronoModel {

    var mode;
    var durationMs;
    var rounds;         // 0 = endless

    hidden var mStates as Lang.Array;

    function initialize() {
        mode = MODE_STOPWATCH;
        mStates = [new RunState(), new RunState()];
        durationMs = loadDuration();
        rounds = loadRounds();
    }

    // ---- State ----------------------------------------------------------

    function state() as RunState {
        return mStates[mode];
    }

    function running() {
        return state().running;
    }

    function finished() {
        return state().finished;
    }

    function laps() {
        return state().laps;
    }

    function roundIndex() {
        return state().roundIndex;
    }

    function isIdle() {
        return state().isIdle();
    }

    function elapsedMs() {
        return state().elapsedMs();
    }

    // The countdown keeps running while the stopwatch page is showing.
    function anyRunning() {
        return mStates[MODE_STOPWATCH].running || mStates[MODE_COUNTDOWN].running;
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

    function startStop() {
        state().startStop();
    }

    function reset() {
        state().reset();
    }

    // Paging between the modes keeps both states, so this only moves the view.
    function switchMode() {
        mode = (mode == MODE_STOPWATCH) ? MODE_COUNTDOWN : MODE_STOPWATCH;
        return true;
    }

    // ---- Laps -----------------------------------------------------------

    function addLap() {
        var current = state();
        if (mode != MODE_STOPWATCH || !current.running) {
            return;
        }
        if (current.laps.size() >= MAX_LAPS) {
            current.laps = current.laps.slice(1, current.laps.size());
        }
        current.laps.add(current.elapsedMs());
    }

    // Length of one lap, not the split.
    function lapDurationAt(index) {
        var all = state().laps;
        if (index < 0 || index >= all.size()) {
            return null;
        }
        if (index == 0) {
            return all[0];
        }
        return all[index] - all[index - 1];
    }

    function lastLapMs() {
        return lapDurationAt(laps().size() - 1);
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
        mStates[MODE_COUNTDOWN].finished = false;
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
        var timer = mStates[MODE_COUNTDOWN] as RunState;
        if (!timer.running || timer.finished) {
            return false;
        }
        var elapsed = timer.elapsedMs();
        if (elapsed < durationMs) {
            return false;
        }

        if (rounds == ROUNDS_ENDLESS || timer.roundIndex < rounds) {
            // Carry the overshoot so rounds do not accumulate drift.
            timer.roundIndex++;
            timer.restartWith(elapsed - durationMs);
            vibrate(false);
            return false;
        }

        timer.stopAt(durationMs);
        timer.finished = true;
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
