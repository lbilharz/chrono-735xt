using Toybox.Application;
using Toybox.Sensor;
using Toybox.System;

// Connect IQ never reports whether the user confirmed the jump: on "yes" this
// app is torn down, on "no" it simply keeps running. So a hand-over can only
// be recognised by an onStop() that follows one closely - a widget is also
// torn down when it times out, and that must not drop the run.
const HANDOVER_WINDOW_MS = 15000;

class ChronoWidget extends Application.AppBase {

    hidden var mModel;
    hidden var mHandedOverAt;

    function initialize() {
        AppBase.initialize();
        mHandedOverAt = null;
    }

    function onStart(state) {
        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
    }

    // Either the app took the run, or the widget just timed out. Keeping the
    // run is the safe mistake, so only a fresh hand-over clears it.
    function onStop(state) {
        if (mModel == null) {
            return;
        }
        if (mHandedOverAt != null
                && System.getTimer() - mHandedOverAt < HANDOVER_WINDOW_MS) {
            mModel.clearRun();
            return;
        }
        mModel.saveRun();
    }

    function handOver() {
        mHandedOverAt = System.getTimer();
        return mModel.handover();
    }

    function getInitialView() {
        mModel = new ChronoModel();
        mModel.restoreRun();
        var view = new WidgetBaseView(mModel);
        return [ view, new WidgetDelegate(view, self) ];
    }
}
