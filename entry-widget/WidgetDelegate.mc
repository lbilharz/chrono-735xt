using Toybox.WatchUi;
using Toybox.System;

// The app's manifest id, dashed as an intent URI wants it.
const APP_INTENT = "manifest-id://d255e90d-e0dc-47e1-9600-b75438924d04";

// Only START is ours: the carousel owns UP, DOWN and BACK on a base view.
class WidgetDelegate extends WatchUi.BehaviorDelegate {

    hidden var mView;

    function initialize(view) {
        BehaviorDelegate.initialize();
        mView = view;
    }

    // The system asks for confirmation and then swaps the apps. fr735xt has no
    // System.isAppInstalled, so the missing app can only be caught, not asked
    // about beforehand.
    function onSelect() {
        try {
            System.exitTo(new System.Intent(APP_INTENT, null));
        } catch (e) {
            mView.showMissing();
        }
        return true;
    }
}
