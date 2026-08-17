using Toybox.WatchUi;

// Tastenbelegung der fr735xt (aus der Geraetedefinition des SDK):
//   enter        -> onSelect          Start / Pause
//   up           -> onPreviousPage    Moduswechsel (wie Seitenwechsel)
//   down         -> onNextPage        Runden bzw. Countdown-Einstellungen
//   up (halten)  -> onMenu            hier bewusst ohne Funktion
//   esc          -> onBack            Runde / Reset / beenden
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

    // Der Moduswechsel liegt auf HOCH. Ein zu langer Druck darf nicht
    // zusaetzlich etwas anderes ausloesen.
    function onMenu() {
        return true;
    }

    // false -> System schliesst die App
    function onBack() {
        return mView.onBackPressed();
    }
}
