using Toybox.WatchUi;
using Toybox.Graphics;

// The widget's store page as a code to scan. Reachable from the About page,
// where DOWN is otherwise idle - the same "DOWN opens the detail" rule the
// laps list and the settings follow.
class QrView extends WatchUi.View {

    hidden var mQr;
    hidden var mTxtScan;

    function initialize() {
        View.initialize();
        mTxtScan = WatchUi.loadResource(Rez.Strings.LabelScan);
    }

    // Held only while the page is open.
    function onShow() {
        mQr = WatchUi.loadResource(Rez.Drawables.WidgetQr);
    }

    function onHide() {
        mQr = null;
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        if (mQr != null) {
            dc.drawBitmap((w - mQr.getWidth()) / 2, h * 13 / 100, mQr);
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 89 / 100, Graphics.FONT_XTINY, mTxtScan,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class QrDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onMenu() {
        return true;
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }
}
