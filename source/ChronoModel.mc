using Toybox.System;
using Toybox.Application;
using Toybox.Attention;
using Toybox.Lang;

enum {
    MODE_STOPWATCH,
    MODE_TIMER,
    MODE_INTERVAL
}
const MODE_COUNT = 3;

enum {
    PHASE_WORK,
    PHASE_REST
}

const DEFAULT_TIMER_MS = 180000;       // 3:00
const DEFAULT_WORK_MS = 60000;         // 1:00
const DEFAULT_REST_MS = 30000;         // 0:30
const MIN_DURATION_MS = 5000;
const MAX_DURATION_MS = 3600000;       // 60:00

const MAX_LAPS = 30;                   // bounded: 128 KB runtime limit
const ROUNDS_ENDLESS = 0;
const MAX_ROUNDS = 50;

const STORAGE_KEY_TIMER = "countdownMs";
const STORAGE_KEY_WORK = "workMs";
const STORAGE_KEY_REST = "restMs";
const STORAGE_KEY_ROUNDS = "countdownRounds";

// One of these per mode, so paging between them keeps all three alive.
class RunState {

    var running;
    var finished;
    var roundIndex;     // current round, 1-based
    var phase;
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
        phase = PHASE_WORK;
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

    // Carry the overshoot so phases do not accumulate drift.
    function restartWith(overshoot) {
        mAccumulated = 0;
        mStartedAt = System.getTimer() - overshoot;
    }
}

// Timing reads System.getTimer(); ticks are never summed, so it cannot drift.
class ChronoModel {

    var mode;
    var timerMs;
    var workMs;
    var restMs;
    var rounds;         // interval only, 0 = endless

    hidden var mStates as Lang.Array;

    function initialize() {
        mode = MODE_STOPWATCH;
        mStates = [new RunState(), new RunState(), new RunState()];
        timerMs = loadDuration(STORAGE_KEY_TIMER, DEFAULT_TIMER_MS);
        workMs = loadDuration(STORAGE_KEY_WORK, DEFAULT_WORK_MS);
        restMs = loadDuration(STORAGE_KEY_REST, DEFAULT_REST_MS);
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

    function phase() {
        return state().phase;
    }

    function isIdle() {
        return state().isIdle();
    }

    // A timer keeps running while another page is showing.
    function anyRunning() {
        for (var i = 0; i < MODE_COUNT; i++) {
            if ((mStates[i] as RunState).running) {
                return true;
            }
        }
        return false;
    }

    // What the current mode counts towards.
    function targetMs() {
        if (mode == MODE_TIMER) {
            return timerMs;
        }
        if (mode == MODE_INTERVAL) {
            return (phase() == PHASE_WORK) ? workMs : restMs;
        }
        return 0;
    }

    // Counting up, or time left.
    function displayMs() {
        if (mode == MODE_STOPWATCH) {
            return state().elapsedMs();
        }
        var rest = targetMs() - state().elapsedMs();
        return (rest < 0) ? 0 : rest;
    }

    function startStop() {
        state().startStop();
    }

    function reset() {
        state().reset();
    }

    // Paging keeps every state, so this only moves the view.
    function switchMode() {
        mode = (mode + 1) % MODE_COUNT;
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
        return lapDurationAt(state().laps.size() - 1);
    }

    function averageLapMs() {
        var count = state().laps.size();
        if (count == 0) {
            return null;
        }
        return state().laps[count - 1] / count;
    }

    function bestLapMs() {
        var count = state().laps.size();
        if (count == 0) {
            return null;
        }
        var best = lapDurationAt(0);
        for (var i = 1; i < count; i++) {
            var lap = lapDurationAt(i);
            if (lap < best) {
                best = lap;
            }
        }
        return best;
    }

    // ---- Settings -------------------------------------------------------

    function clampDuration(value) {
        if (value < MIN_DURATION_MS) {
            return MIN_DURATION_MS;
        }
        return (value > MAX_DURATION_MS) ? MAX_DURATION_MS : value;
    }

    function nextRounds(value, delta) {
        var next = value + delta;
        if (next < ROUNDS_ENDLESS) {
            return ROUNDS_ENDLESS;
        }
        return (next > MAX_ROUNDS) ? MAX_ROUNDS : next;
    }

    // One flash write per commit, never per keypress.
    function setTimer(value) {
        timerMs = clampDuration(value);
        mStates[MODE_TIMER].finished = false;
        save(STORAGE_KEY_TIMER, timerMs);
    }

    function setInterval(work, rest, roundCount) {
        workMs = clampDuration(work);
        restMs = (rest < 0) ? 0 : rest;
        rounds = roundCount;
        mStates[MODE_INTERVAL].finished = false;
        save(STORAGE_KEY_WORK, workMs);
        save(STORAGE_KEY_REST, restMs);
        save(STORAGE_KEY_ROUNDS, rounds);
    }

    // ---- Run ------------------------------------------------------------

    // Call per tick. Polls every mode, not just the visible one.
    function poll() {
        pollTimer();
        pollInterval();
    }

    hidden function pollTimer() {
        var timer = mStates[MODE_TIMER] as RunState;
        if (!timer.running || timer.finished || timer.elapsedMs() < timerMs) {
            return;
        }
        timer.stopAt(timerMs);
        timer.finished = true;
        vibrate(true);
    }

    // Rounds count work phases; the last one is not followed by a rest.
    hidden function pollInterval() {
        var interval = mStates[MODE_INTERVAL] as RunState;
        if (!interval.running || interval.finished) {
            return;
        }
        var target = (interval.phase == PHASE_WORK) ? workMs : restMs;
        var elapsed = interval.elapsedMs();
        if (elapsed < target) {
            return;
        }
        var overshoot = elapsed - target;

        if (interval.phase == PHASE_REST) {
            interval.roundIndex++;
            interval.phase = PHASE_WORK;
            interval.restartWith(overshoot);
            vibrate(false);
            return;
        }

        var lastRound = (rounds != ROUNDS_ENDLESS && interval.roundIndex >= rounds);
        if (lastRound) {
            interval.stopAt(target);
            interval.finished = true;
            vibrate(true);
            return;
        }

        if (restMs > 0) {
            interval.phase = PHASE_REST;
        } else {
            interval.roundIndex++;
        }
        interval.restartWith(overshoot);
        vibrate(false);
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

    hidden function loadDuration(key, fallback) {
        var stored = readValue(key);
        if (stored != null && stored >= 0 && stored <= MAX_DURATION_MS) {
            return stored;
        }
        return fallback;
    }

    hidden function loadRounds() {
        var stored = readValue(STORAGE_KEY_ROUNDS);
        if (stored != null && stored >= ROUNDS_ENDLESS && stored <= MAX_ROUNDS) {
            return stored;
        }
        return 8;
    }

    hidden function readValue(key) {
        if (!(Application has :Storage)) {
            return null;
        }
        var stored = Application.Storage.getValue(key);
        return (stored instanceof Lang.Number) ? stored : null;
    }

    hidden function save(key, value) {
        if (Application has :Storage) {
            Application.Storage.setValue(key, value);
        }
    }
}
