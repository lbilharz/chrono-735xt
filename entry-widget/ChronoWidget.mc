using Toybox.Application;
using Toybox.System;

// Connect IQ never reports whether the user confirmed the jump: on "yes" this
// app is torn down, on "no" it simply keeps running. So a hand-over can only be
// recognised by an onStop() that follows one closely - a widget is also torn
// down when it times out, and that must not drop the run.
const HANDOVER_WINDOW_MS = 15000;

class ChronoWidget extends Application.AppBase {

    hidden var mRun;
    hidden var mView;
    hidden var mHandedOverAt;

    function initialize() {
        AppBase.initialize();
        mHandedOverAt = null;
    }

    function onStart(state) {
    }

    // Either the app took the run, or the widget just timed out. Keeping it is
    // the safe mistake, so only a fresh hand-over clears it.
    function onStop(state) {
        if (mRun == null) {
            return;
        }
        if (mHandedOverAt != null
                && System.getTimer() - mHandedOverAt < HANDOVER_WINDOW_MS) {
            mRun.clear();
            return;
        }
        if (mView != null) {
            mView.flush();   // a deferred write must not be lost on teardown
        }
    }

    function handOver() {
        mHandedOverAt = System.getTimer();
        return mRun.handover();
    }

    function getInitialView() {
        mRun = new WidgetRun();
        mRun.restore();
        mView = new WidgetView(mRun);
        return [ mView, new WidgetDelegate(mView, self) ];
    }
}
