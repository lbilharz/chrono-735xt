using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;

const LAP_ROWS = 3;
const LAP_FONT = Graphics.FONT_MEDIUM;

// Lap list, newest first. Reachable from the stopwatch only.
class LapsView extends WatchUi.View {

    hidden var mModel;
    hidden var mOffset;
    hidden var mTxtTitle;
    hidden var mTxtEmpty;
    hidden var mTxtAvg;
    hidden var mTxtBest;

    hidden var mYTitle;
    hidden var mYSummary;
    hidden var mYFirst;
    hidden var mRowStep;

    function initialize(model) {
        View.initialize();
        mModel = model;
        mOffset = 0;
        mTxtTitle = WatchUi.loadResource(Rez.Strings.TitleLaps);
        mTxtEmpty = WatchUi.loadResource(Rez.Strings.LabelNoLaps);
        mTxtAvg = WatchUi.loadResource(Rez.Strings.LabelAvg);
        mTxtBest = WatchUi.loadResource(Rez.Strings.LabelBest);
    }

    function onLayout(dc) {
        var h = dc.getHeight();
        mYTitle = h * 3 / 100;
        mYSummary = h * 22 / 100;
        mYFirst = h * 47 / 100;
        mRowStep = dc.getFontHeight(LAP_FONT) * 5 / 3;
    }

    function scroll(direction) {
        var count = mModel.laps().size();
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
        var count = mModel.laps().size();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, mYTitle, Graphics.FONT_TINY, mTxtTitle,
            Graphics.TEXT_JUSTIFY_CENTER);

        if (count == 0) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h / 2, Graphics.FONT_MEDIUM, mTxtEmpty,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        drawSummary(dc, mYSummary);

        // Row 0 is the newest lap. Lower rows sit where the edge curves in,
        // so each one takes its margins from its own line.
        for (var row = 0; row < LAP_ROWS; row++) {
            var index = count - 1 - mOffset - row;
            if (index < 0) {
                break;
            }
            var y = mYFirst + row * mRowStep;
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(Layout.leftAt(dc, y, 12), y, LAP_FONT,
                (index + 1).format("%d"), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(Layout.rightAt(dc, y, 90), y, LAP_FONT,
                TimeFormat.ms(mModel.lapDurationAt(index)),
                Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Average and best, only worth showing from two laps on.
    hidden function drawSummary(dc, centerY) {
        var average = mModel.averageLapMs();
        if (average == null || mModel.laps().size() < 2) {
            return;
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(Layout.leftAt(dc, centerY, 12), centerY, Graphics.FONT_XTINY,
            mTxtAvg + " " + TimeFormat.ms(average),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(Layout.rightAt(dc, centerY, 88), centerY, Graphics.FONT_XTINY,
            mTxtBest + " " + TimeFormat.ms(mModel.bestLapMs()),
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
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
