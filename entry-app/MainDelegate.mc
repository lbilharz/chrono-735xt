using Toybox.WatchUi;

// fr735xt buttons, per the SDK device definition:
//   enter -> onSelect        start / pause
//   up    -> onPreviousPage  switch mode
//   down  -> onNextPage      laps or settings
//   hold  -> onMenu          unused on purpose
//   esc   -> onBack          lap / reset / exit
class MainDelegate extends WatchUi.BehaviorDelegate {

    hidden var mView;

    function initialize(view) {
        BehaviorDelegate.initialize();
        mView = view;
    }

    function onSelect() {
        mView.onStartStop();
        return true;
    }

    function onPreviousPage() {
        mView.onSwitchMode();
        return true;
    }

    function onNextPage() {
        mView.onOpenDetail();
        return true;
    }

    // UP already switches mode; holding it must not add a second action.
    function onMenu() {
        return true;
    }

    // false -> the system closes the app
    function onBack() {
        return mView.onBackPressed();
    }
}
