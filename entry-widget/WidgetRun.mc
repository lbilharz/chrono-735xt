using Toybox.System;
using Toybox.Application;
using Toybox.Lang;

// The widget's entire state: one stopwatch. The app's model carries three
// modes, laps, alerts and stored settings, and none of that is reachable from
// a carousel page - so none of it is loaded here either. What the carousel
// waits for at launch is code, and this is the least of it.
class WidgetRun {

    var running;

    hidden var mStartedAt;
    hidden var mAccumulated;

    function initialize() {
        running = false;
        mStartedAt = 0;
        mAccumulated = 0;
    }

    function elapsedMs() {
        if (running) {
            return mAccumulated + (System.getTimer() - mStartedAt);
        }
        return mAccumulated;
    }

    function isIdle() {
        return !running && mAccumulated == 0;
    }

    // One button, so one cycle: start, stop, start over. A pause that can be
    // resumed needs a second button, and that is what the app is for.
    function press() {
        if (running) {
            mAccumulated += System.getTimer() - mStartedAt;
            running = false;
            return;
        }
        mAccumulated = 0;
        mStartedAt = System.getTimer();
        running = true;
    }

    function save() {
        if (Application has :Storage) {
            Application.Storage.setValue(STORAGE_KEY_RUN,
                [ running, mAccumulated, mStartedAt ]);
        }
    }

    function clear() {
        initialize();
        save();
    }

    // getTimer() counts from boot, not from app start, so a run survives the
    // widget being torn down. A negative delta means the watch rebooted or the
    // timer rolled over; then the elapsed time would be a guess, so keep what
    // is known and stay stopped rather than invent a number.
    function restore() {
        if (!(Application has :Storage)) {
            return;
        }
        var stored = Application.Storage.getValue(STORAGE_KEY_RUN) as Lang.Array;
        if (stored == null || stored.size() < 3) {
            return;
        }
        mAccumulated = stored[1];
        mStartedAt = stored[2];
        running = (stored[0] != null) && stored[0]
            && (System.getTimer() - mStartedAt >= 0);
    }

    function handover() {
        return {
            HANDOVER_AT => mStartedAt,
            HANDOVER_ACC => mAccumulated,
            HANDOVER_ON => running
        };
    }
}
