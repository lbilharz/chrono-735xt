# Chrono — Stoppuhr & Countdown für Forerunner 735XT

Connect-IQ-App (`watch-app`) für genau ein Zielgerät: `fr735xt`.
Gebaut wird über die Kommandozeile, WebStorm dient nur als Editor.

## Einmalig: Developer Key

Ohne Key baut `monkeyc` nicht. Der Key ist deine Entwickler-Identität und
gehört *nicht* ins Repo.

```bash
mkdir -p ~/.Garmin
openssl genrsa -out ~/.Garmin/developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt \
    -in ~/.Garmin/developer_key.pem -out ~/.Garmin/developer_key
chmod 600 ~/.Garmin/developer_key*
```

Die Skripte erwarten ihn unter `~/.Garmin/developer_key`; ein anderer Pfad
geht über die Umgebungsvariable `DEVELOPER_KEY`.

## Bauen und Starten

```bash
./build.sh              # Debug-Build   -> bin/chrono.prg
./build.sh --release    # optimiert, ohne Debug-Infos
./run.sh                # Build + Simulator
./install.sh            # Release-Build auf die per USB angeschlossene Uhr
./export.sh             # Store-Paket   -> bin/chrono.iq (Weg ohne Kabel)
```

`sdk.env` liest die aktive SDK-Version aus `current-sdk.cfg` — im SDK Manager
umschalten reicht, hier ist nichts fest verdrahtet.

## Auf die Uhr — ohne Datenkabel

`install.sh` braucht die Uhr als Laufwerk unter `/Volumes`, also ein Clip-Kabel
mit Datenleitungen. Ohne so ein Kabel geht es über den Store, ohne dass die App
jemals öffentlich wird:

1. `./export.sh` → `bin/chrono.iq` (enthält alle Firmware-Varianten der 735XT)
2. Bei <https://apps.garmin.com/developer/dashboard> als neue App hochladen und
   **nicht** veröffentlichen — Status „pending" ist dauerhaft in Ordnung
3. Den Dashboard-Link der App aufs Handy schicken und dort im Browser öffnen,
   angemeldet mit demselben Garmin-Konto wie in der Connect-IQ-App
4. Der Link springt in die Connect-IQ-App, dort „Installieren" — die App landet
   beim nächsten Bluetooth-Sync auf der Uhr

Wichtig: Der Developer Key ist die Identität gegenüber dem Store. Immer
denselben Key behalten, sonst gilt ein Upload als fremde App.

## WebStorm

Die Run-Configurations liegen im Projekt unter `.run/` und erscheinen nach dem
Öffnen automatisch im Run-Dropdown: **Build**, **Run in Simulator**,
**Install to Watch**, **Export .iq**.

Für Syntax-Highlighting von `.mc` (WebStorm kennt Monkey C nicht):
Settings → Editor → File Types → neuen Typ „Monkey C" anlegen,
Zeilenkommentar `//`, Blockkommentar `/*` … `*/`, Wildcard `*.mc`,
Keywords z. B. `class function var const enum module using return if else for
while new self me hidden static instanceof has null true false`.

Autocomplete für die Toybox-API gibt es damit nicht — die API-Referenz liegt
offline im SDK unter `.../Sdks/<version>/doc/index.html`.

## Bedienung

HOCH wechselt die Seite, RUNTER öffnet was zur Seite gehört — dieselbe Logik
wie zwischen den Aktivitäten der Uhr.

Die beiden Seiten heißen oben im Titel **CHRONO** und **TIMER**. In den
Hinweiszeilen stehen dagegen weiter „Stoppuhr" und „Countdown", weil dort die
Funktion gemeint ist und nicht der Name der Seite.

| Taste | Stoppuhr | Countdown |
|---|---|---|
| START (`enter`) | Start / Pause / Weiter | Start / Pause / Weiter |
| HOCH (`up`) | → Countdown | → Stoppuhr |
| RUNTER (`down`) | Rundenliste | Einstellungen |
| ZURÜCK (`esc`) | läuft → Runde · gestoppt → Reset · im Ruhezustand → App verlassen | gestoppt → Reset · im Ruhezustand → App verlassen |
| HOCH halten (Menü) | ohne Funktion | ohne Funktion |

Oben stehen Herzfrequenz links und Akku rechts neben dem Modus. Beides ist ohne
`uses-permission` zugänglich (`Activity.getActivityInfo()`,
`System.getSystemStats()`), im Store taucht also keine Berechtigung auf. Die
Herzfrequenz bleibt leer, solange der Sensor keinen Wert liefert.

Unten stehen zwei Hinweiszeilen wie in den Systemansichten der Uhr: Symbol für
die Taste, dahinter das Wort. Im Ruhezustand steht dort, wohin HOCH und RUNTER
führen, sonst was START und ZURÜCK gerade tun. Beide Zeilen teilen sich eine
linke Kante — und zwar die der großen Zeit, damit der Block bei wechselnder
Textlänge nicht springt.

Die Symbole (▲ ▼ ▶ ‖ ←) sind mit `fillPolygon`/`fillRectangle` gezeichnet.
Connect IQ hat **keine Icon-Schrift** und gibt die Systemglyphen nicht an Apps
weiter; `^` und `v` aus der Textschrift sitzen unterschiedlich hoch und wirken
unterschiedlich groß. Alle Symbole sitzen in derselben 11 × 9-Box, damit die
Zeilen gleich aussehen. Für ZURÜCK steht ein Linkspfeil statt des gebogenen
Hakens der Tastenbeschriftung — der ist bei 11 px nicht mehr lesbar.

Die vertikale Aufteilung steht als Konstanten in [MainView.mc](source/MainView.mc)
und beruht auf im Simulator gemessenen Schrifthöhen: Kopfzeile 19 px, Zeit 59 px
(`FONT_NUMBER_HOT`), Durchgangszähler bis 47 px (`FONT_NUMBER_MEDIUM`), zwei
Hinweiszeilen à 19 px. Nebenbei: `FONT_NUMBER_MILD` ist mit 29 px kleiner als
`FONT_LARGE` mit 32 px — der Name führt in die Irre.

In der Einstellungsansicht verstellen HOCH/RUNTER das fokussierte Feld, START
springt zum nächsten (Minuten → Sekunden → Runden), ZURÜCK übernimmt und
schließt. Minuten gehen in Einerschritten, Sekunden in Fünfern, Runden in
Einern.

**Ein Druck ist immer genau ein Schritt** — egal ob getippt, gehalten oder von
der Uhr wiederholt. Die Schrittweite hängt am Feld, nicht an der Haltedauer.

Das war vorher anders und funktionierte nicht: `onKeyPressed`/`onKeyReleased`
kommen auf der fr735xt **nicht** an, nur im Simulator. Auf der Uhr lief deshalb
nur der Fallback, der die Schrittweite aus der Ereignisrate ableitete — und die
Auto-Wiederholung beim Halten liegt langsamer als schnelles Tippen. Ergebnis:
Halten blieb bei 1 s, schnelles Tippen sprang auf 10 s. Halten und Tippen sind
über die Rate nicht sauber zu trennen, deshalb jetzt feste Schrittweiten pro
Feld. Der Key-Event-Pfad bleibt für Geräte drin, die ihn liefern; er wiederholt
dann nur schneller, mit derselben Schrittweite.

Countdown-Durchgänge: 1 = einmalig, 2–50 = Intervalle, 0 = endlos. Zwischen den
Durchgängen vibriert die Uhr doppelt, am Ende dreifach. **Töne gibt es nicht**, die
735XT hat keine `TONE_*`-Symbole in ihrer API. Der Überhang eines Durchgangs
wird in den nächsten mitgenommen, damit sich über viele Intervalle nichts
aufaddiert.

Dauer und Durchgänge überleben den App-Neustart (`Application.Storage`).
Geschrieben wird **nicht** pro Tastendruck, sondern einmal beim Schließen der
Einstellungen — ein Flash-Write pro Tastendruck lässt auf CIQ-2-Hardware die
Eingabequeue volllaufen (Tasten „hängen" und werden verzögert nachgeholt). Aus
demselben Grund werden die Ressourcen-Strings einmal in `initialize()` geladen
statt bei jedem `onUpdate`.

## Was das Gerät vorgibt

Aus `~/Library/Application Support/Garmin/ConnectIQ/Devices/fr735xt/`:

| | |
|---|---|
| Connect IQ | 2.4.1 (FW 9.10) bzw. 2.4.5 (FW 9.30) |
| Display | 215 × 180, semi-round, MIP, kein Touch |
| Farbtiefe | 4 bpp, feste 14-Farben-Palette, kein Alpha-Blending |
| Speicher `watch-app` | 131.072 Bytes zur Laufzeit |
| Launcher-Icon | 40 × 40 |
| Tasten | `enter`→onSelect · `up`→onPreviousPage · `down`→onNextPage · `up` halten→onMenu · `esc`→onBack |

Alles, was nach API 2.4 kam (Glances, Complications, `Application.Properties`,
moderne UI-Layer), steht **nicht** zur Verfügung. Die Onlinedoku beschreibt die
aktuelle API — im Zweifel gilt die Geräte-API im SDK.

Das Speicherlimit ist der Peak-Verbrauch zur Laufzeit, nicht die `.prg`-Größe.
Im Simulator sichtbar unter File → View Memory.

## Aufbau

```
manifest.xml            Ziel-Gerät, App-Typ, UUID, Sprachen
monkey.jungle           Build-Definition (Quellen/Ressourcen werden automatisch gefunden)
source/
  ChronoApp.mc          AppBase, liefert View + Delegate
  ChronoModel.mc        Zustand: Modus, Laufzeit, Runden, Dauer, Durchgänge, Alarm
  MainView.mc           Hauptanzeige + 100-ms-Ticker
  MainDelegate.mc       Tastenbelegung der Hauptanzeige
  SettingsView.mc       Dauer und Durchgänge auf einem Schirm
  AdjustView.mc         Basis: Tastenwiederholung beim Halten, plus Delegate
  LapsView.mc           Rundenliste der Stoppuhr
  TimeFormat.mc         gemeinsame Zeitformatierung und Schriftwahl
resources/              Standard (englisch) + Launcher-Icon
resources-deu/          deutsche Strings
```

Die Zeitmessung nutzt `System.getTimer()` als Referenz und summiert nie über
Ticks auf — die Anzeige kann dadurch nicht driften, auch wenn ein Tick ausfällt.

## Nächste Schritte

- Pause zwischen den Intervallen (Arbeits- und Erholungsphase getrennt)
- Rundenzeiten nach dem Stoppen als Zusammenfassung (Schnitt, Bestzeit)
- Countdown-Presets, damit mehrere Zeiten ohne Umstellen bereitstehen

Der Punkt „Bildschirm wachhalten" hat sich erledigt: Das MIP-Display der 735XT
ist ohnehin dauerhaft sichtbar, nur die Beleuchtung schaltet ab.
