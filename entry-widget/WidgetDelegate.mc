using Toybox.WatchUi;
using Toybox.System;

// The app, by the id in its manifest. The store id is the fallback: a manifest
// id covers a sideloaded copy too, so it is worth trying first.
const APP_BY_MANIFEST = "manifest-id://d255e90d-e0dc-47e1-9600-b75438924d04";
const APP_BY_STORE = "store-id://497be98e-42f6-4bc6-a0c2-0a9a9c76f0ed";

// Only START and a held UP reach a widget base view; UP, DOWN and BACK belong
// to the carousel.
class WidgetDelegate extends WatchUi.BehaviorDelegate {

    hidden var mView;
    hidden var mWidget;

    function initialize(view, widget) {
        BehaviorDelegate.initialize();
        mView = view;
        mWidget = widget;
    }

    function onSelect() {
        mView.onStartStop();
        return true;
    }

    // Hand the run to the app and follow it there.
    function onMenu() {
        var failure = launch(APP_BY_MANIFEST);
        if (failure != null) {
            failure = launch(APP_BY_STORE);
        }
        if (failure != null) {
            mView.showMissing(failure);
        }
        return true;
    }

    // null once the system has taken the request; otherwise something to show.
    // The arguments must be a Dictionary - passing null raises "Expected
    // Dictionary" here, whatever the documentation says about null.
    hidden function launch(uri) {
        try {
            System.exitTo(new System.Intent(uri, mWidget.handOver()));
            return null;
        } catch (e instanceof System.AppNotInstalledException) {
            return "";
        } catch (e) {
            var message = e.getErrorMessage();
            return (message == null) ? "?" : message;
        }
    }
}
