using Toybox.WatchUi;

// The app's main view. Same screen as the widget's, plus the one thing only
// the app carries: the code that points back at the widget.
class AppMainView extends MainView {

    function initialize(model) {
        MainView.initialize(model);
    }

    hidden function openAbout() {
        WatchUi.pushView(new QrView(), new QrDelegate(), WatchUi.SLIDE_UP);
    }
}
