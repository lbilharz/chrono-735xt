using Toybox.WatchUi;
using Toybox.Timer;

const HOLD_REPEAT_MS = 200;    // Wiederholrate beim Halten

// Basis fuer Ansichten, in denen HOCH/RUNTER einen Wert verstellen.
//
// Ein Druck ist immer genau ein Schritt - egal ob getippt, gehalten oder von
// der Uhr wiederholt. Wie gross ein Schritt ist, entscheidet das Feld, nicht
// die Haltedauer. Alles andere war nicht verlaesslich: Key-Events kommen auf
// der fr735xt nicht an (nur im Simulator), und aus der Ereignisrate laesst
// sich Halten nicht sauber von schnellem Tippen unterscheiden.
//
// Wo Key-Events ankommen, wiederholt der Timer die Schritte beim Halten -
// gleiche Schrittweite, nur schneller hintereinander.
class AdjustView extends WatchUi.View {

    hidden var mHoldTimer;
    hidden var mHoldDir;
    hidden var mKeyEventsSeen;

    function initialize() {
        View.initialize();
        mHoldTimer = new Timer.Timer();
        mHoldDir = 0;
        mKeyEventsSeen = false;
    }

    function onHide() {
        mHoldTimer.stop();
        mHoldDir = 0;
    }

    // ---- Von den Unterklassen zu ueberschreiben -------------------------

    // Betrag eines Schritts im gerade fokussierten Feld.
    function stepSize() {
        return 1;
    }

    function applyDelta(delta) {
    }

    function onSelectPressed() {
    }

    function onBackPressed() {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }

    // ---- Eingaben ------------------------------------------------------

    // true = Ereignis verbraucht, also kein Menue und keine Page-Behaviors.
    function onKeyDown(direction) {
        mKeyEventsSeen = true;
        mHoldDir = direction;
        step(direction);
        mHoldTimer.start(method(:onHoldTick), HOLD_REPEAT_MS, true);
        return true;
    }

    function onKeyUp() {
        if (mHoldDir == 0) {
            return false;
        }
        mHoldTimer.stop();
        mHoldDir = 0;
        return true;
    }

    function onHoldTick() {
        if (mHoldDir == 0) {
            return;
        }
        step(mHoldDir);
    }

    // Page-Behavior: auf der Uhr der einzige Weg, hier ankommen die einzelnen
    // Druecke und die Auto-Wiederholung beim Halten.
    function onStep(direction) {
        if (mKeyEventsSeen) {
            return;
        }
        step(direction);
    }

    hidden function step(direction) {
        applyDelta(direction * stepSize());
        WatchUi.requestUpdate();
    }
}

// Tastenbelegung der Einstellansichten.
class AdjustDelegate extends WatchUi.BehaviorDelegate {

    hidden var mView;

    function initialize(view) {
        BehaviorDelegate.initialize();
        mView = view;
    }

    function onKeyPressed(keyEvent) {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            return mView.onKeyDown(1);
        }
        if (key == WatchUi.KEY_DOWN) {
            return mView.onKeyDown(-1);
        }
        return false;
    }

    function onKeyReleased(keyEvent) {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            return mView.onKeyUp();
        }
        return false;
    }

    function onPreviousPage() {
        mView.onStep(1);
        return true;
    }

    function onNextPage() {
        mView.onStep(-1);
        return true;
    }

    function onSelect() {
        mView.onSelectPressed();
        return true;
    }

    // Hier gibt es kein Menue - langes Halten von HOCH darf nichts ausloesen.
    function onMenu() {
        return true;
    }

    function onBack() {
        mView.onBackPressed();
        return true;
    }
}
