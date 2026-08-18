using Toybox.Lang;
using Toybox.Graphics;

// Time formatting and font choice, shared across views.
module TimeFormat {

    // mm:ss.t, or h:mm:ss past an hour
    function ms(value) {
        if (value < 0) {
            value = 0;
        }
        var totalSec = value / 1000;
        var hours = totalSec / 3600;
        var minutes = (totalSec % 3600) / 60;
        var seconds = totalSec % 60;

        if (hours > 0) {
            return Lang.format("$1$:$2$:$3$", [
                hours.format("%d"), minutes.format("%02d"), seconds.format("%02d")
            ]);
        }
        return Lang.format("$1$:$2$.$3$", [
            minutes.format("%02d"), seconds.format("%02d"), ((value % 1000) / 100).format("%d")
        ]);
    }

    // mm:ss, for durations that always land on whole seconds
    function seconds(value) {
        if (value < 0) {
            value = 0;
        }
        var totalSec = value / 1000;
        return Lang.format("$1$:$2$", [
            (totalSec / 60).format("%d"), (totalSec % 60).format("%02d")
        ]);
    }

    // Largest font from the list that fits; last entry is the fallback.
    function fitFont(dc, text, maxWidth, candidates as Lang.Array) {
        if (candidates == null || candidates.size() == 0) {
            return Graphics.FONT_SMALL;
        }
        for (var i = 0; i < candidates.size(); i++) {
            if (dc.getTextWidthInPixels(text, candidates[i]) <= maxWidth) {
                return candidates[i];
            }
        }
        return candidates[candidates.size() - 1];
    }

    // Largest number font that fits the given width.
    function fittingFont(dc, text, maxWidth) {
        return fitFont(dc, text, maxWidth, [
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD
        ]);
    }
}
