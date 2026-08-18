using Toybox.WatchUi;
using Toybox.Timer;

const HOLD_REPEAT_MS = 200;    // repeat rate while held

// Base for views where UP/DOWN change a value.
//
// One press is always exactly one step. Step size comes from the field, never
// from how long a button is held: the fr735xt delivers no key events (only the
// simulator does), and event rate cannot tell holding from fast tapping.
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

    // ---- Overridden by subclasses ---------------------------------------

    // Step size of the focused field.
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

    // ---- Input ----------------------------------------------------------

    // true = consumed, so no menu and no page behaviors follow.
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

    // Page behavior: the only path on the watch, including auto-repeat.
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

// Button mapping for the settings views.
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

    // No menu here, so a long UP press must do nothing.
    function onMenu() {
        return true;
    }

    function onBack() {
        mView.onBackPressed();
        return true;
    }
}
