using Toybox.Application;
using Toybox.Sensor;

class ChronoApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
        // Wrist HR is off outside an activity; ask for it explicitly.
        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
    }

    function onStop(state) {
    }

    function getInitialView() {
        var view = new MainView(new ChronoModel());
        return [ view, new MainDelegate(view) ];
    }
}
