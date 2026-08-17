using Toybox.Lang;
using Toybox.Graphics;

// Gemeinsame Zeitdarstellung fuer Haupt- und Einstellungsansicht.
module TimeFormat {

    // mm:ss.z bzw. h:mm:ss ab einer Stunde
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

    // mm:ss ohne Zehntel - fuer die Dauer, die immer auf Sekunden endet.
    function seconds(value) {
        if (value < 0) {
            value = 0;
        }
        var totalSec = value / 1000;
        return Lang.format("$1$:$2$", [
            (totalSec / 60).format("%d"), (totalSec % 60).format("%02d")
        ]);
    }

    // Groesste Schrift aus der Liste, die noch in maxWidth passt. Die Liste
    // laeuft von gross nach klein, das letzte Element ist die Notloesung.
    function fitFont(dc, text, maxWidth, candidates as Lang.Array) {
        for (var i = 0; i < candidates.size(); i++) {
            if (dc.getTextWidthInPixels(text, candidates[i]) <= maxWidth) {
                return candidates[i];
            }
        }
        return candidates[candidates.size() - 1];
    }

    // Groesste Zahlenschrift waehlen, die noch auf 215 px passt.
    function fittingFont(dc, text, w) {
        return fitFont(dc, text, w - 12, [
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD
        ]);
    }
}
