using Toybox.Application;
using Toybox.Sensor;

class ChronoApp extends Application.AppBase {

    hidden var mModel;

    function initialize() {
        AppBase.initialize();
        mModel = new ChronoModel(true);
    }

    // state carries a running stopwatch when the widget handed one over.
    // getTimer() counts from boot, so its start point is still valid here.
    function onStart(state) {
        mModel.acceptHandover(state);
        // Wrist HR is off outside an activity; ask for it explicitly.
        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
    }

    function onStop(state) {
    }

    function getInitialView() {
        var view = new AppMainView(mModel);
        return [ view, new MainDelegate(view) ];
    }
}
