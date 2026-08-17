using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

const LAP_ROWS = 3;

// Rundenliste der Stoppuhr, neueste zuerst. Nur aus dem Stoppuhr-Modus
// erreichbar - im Countdown gibt es keine Runden.
class LapsView extends WatchUi.View {

    hidden var mModel;
    hidden var mOffset;
    hidden var mTxtTitle;
    hidden var mTxtEmpty;

    function initialize(model) {
        View.initialize();
        mModel = model;
        mOffset = 0;
        mTxtTitle = WatchUi.loadResource(Rez.Strings.TitleLaps);
        mTxtEmpty = WatchUi.loadResource(Rez.Strings.LabelNoLaps);
    }

    function scroll(direction) {
        var count = mModel.laps.size();
        var next = mOffset + direction;
        if (next < 0 || next > count - LAP_ROWS) {
            return;
        }
        mOffset = next;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var count = mModel.laps.size();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 3 / 100, Graphics.FONT_TINY, mTxtTitle,
            Graphics.TEXT_JUSTIFY_CENTER);

        if (count == 0) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h / 2, Graphics.FONT_MEDIUM, mTxtEmpty,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        // Zeile 0 = juengste Runde. Der Rand ist rund, deshalb nicht ganz aussen.
        var top = h * 36 / 100;
        var rowHeight = h * 24 / 100;
        for (var row = 0; row < LAP_ROWS; row++) {
            var index = count - 1 - mOffset - row;
            if (index < 0) {
                break;
            }
            var y = top + row * rowHeight;
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w * 12 / 100, y, Graphics.FONT_MEDIUM,
                (index + 1).format("%d"), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w * 90 / 100, y, Graphics.FONT_MEDIUM,
                TimeFormat.ms(mModel.lapDurationAt(index)),
                Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}

class LapsDelegate extends WatchUi.BehaviorDelegate {

    hidden var mView;

    function initialize(view) {
        BehaviorDelegate.initialize();
        mView = view;
    }

    function onPreviousPage() {
        mView.scroll(-1);
        return true;
    }

    function onNextPage() {
        mView.scroll(1);
        return true;
    }

    function onMenu() {
        return true;
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }
}
