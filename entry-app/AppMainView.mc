using Toybox.WatchUi;

// The app's main view: the main screen plus everything DOWN reaches - laps,
// settings, and the code that points back at the widget.
class AppMainView extends MainView {

    function initialize(model) {
        MainView.initialize(model);
    }

    function onOpenDetail() {
        if (mModel.mode == MODE_ABOUT) {
            WatchUi.pushView(new QrView(), new QrDelegate(), WatchUi.SLIDE_UP);
            return;
        }
        if (mModel.mode == MODE_STOPWATCH) {
            var laps = new LapsView(mModel);
            WatchUi.pushView(laps, new LapsDelegate(laps), WatchUi.SLIDE_UP);
            return;
        }
        if (mModel.running()) {
            return;   // no edits while running
        }
        var settings = new SettingsView(mModel);
        WatchUi.pushView(settings, new AdjustDelegate(settings), WatchUi.SLIDE_UP);
    }
}
