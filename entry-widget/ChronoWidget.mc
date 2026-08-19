using Toybox.Application;

// Widget entry point: a shortcut into the watch app, nothing more. It keeps no
// state and needs no sensors, so it asks for no permissions either.
class ChronoWidget extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
    }

    function onStop(state) {
    }

    function getInitialView() {
        var view = new WidgetBaseView();
        return [ view, new WidgetDelegate(view) ];
    }
}
