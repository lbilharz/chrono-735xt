# Chrono

Stopwatch and interval timer for the Garmin Forerunner 735XT and 265.
Connect IQ watch app, plus a shortcut widget for the 735XT, built from the
command line.

## Setup

The build needs a developer key, which stays out of the repo:

```bash
mkdir -p ~/.Garmin
openssl genrsa -out ~/.Garmin/developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt \
    -in ~/.Garmin/developer_key.pem -out ~/.Garmin/developer_key
```

Override the path with `DEVELOPER_KEY` if you keep it elsewhere. The SDK comes
from `current-sdk.cfg`, so switching versions in the SDK Manager is enough.

```bash
./build.sh            # -> bin/chrono.prg
./build.sh --widget   # -> bin/chrono-widget.prg
./run.sh              # build + simulator
./install.sh          # sideload to a mounted watch
./export.sh           # -> bin/chrono.iq for the store
./export.sh --widget  # -> bin/chrono-widget.iq
```

`DEVICE` picks the target for the first three, e.g. `DEVICE=fr265 ./run.sh`.
`export.sh` always builds every product in the manifest.

WebStorm picks up the run configurations in `.run/` automatically. It has no
Monkey C support; register `*.mc` under Settings > Editor > File Types for
highlighting. The API reference ships offline with the SDK.

Without a data cable, `export.sh` is the way onto the watch: upload the `.iq`
to <https://apps.garmin.com/developer/dashboard>, leave it unpublished, open the
app's dashboard link on your phone, install from the Connect IQ app.

## Controls

Three pages, cycled with UP: **Chrono** counts up with laps, **Timer** counts
one duration down, **Interval** alternates work and rest for a number of rounds.

| Button | Chrono | Timer | Interval |
|---|---|---|---|
| START | start / pause / resume | ← | ← |
| UP | → Timer | → Interval | → Chrono |
| DOWN | lap list | settings | settings |
| BACK | lap · reset · exit | reset · exit | reset · exit |

In settings, UP/DOWN change the focused field and START moves to the next one,
minutes and seconds separately. BACK saves and closes. Minutes step by 1,
seconds by 5, rounds by 1.

Rounds count work phases, and the last one has no rest after it. Set rounds to
0 for endless. Two buzzes on a phase change, three at the end.

Every page keeps its own state, so paging only changes the view. A running timer
keeps counting, and still alerts, while another page is showing. Leaving the app
stops everything: a watch app is killed on exit, and CIQ 2.4 background services
only wake every five minutes, which is useless for an alarm.

## Notes on the devices

| | 735XT | 265 |
|---|---|---|
| Connect IQ | 2.4 | 5.2 |
| Display | 215 × 180 semi-round MIP | 416 × 416 round AMOLED |
| Colors | 4 bpp, 14 fixed, no alpha | 16 bpp |
| App memory | 131,072 | 786,432 |
| Buttons | enter, up, down, menu, esc | the same five, plus touch |

The 735XT is the tight one, so it sets the rules. Things that cost time to
find out there:

- No key events. `onKeyPressed`/`onKeyReleased` fire in the simulator but not on
  the watch, so hold-to-accelerate cannot work. Step sizes are per field instead.
- No tones. The API has no `TONE_*` symbols here; alerts are vibration only.
- No icon font, and no way to draw the system status bar. The hint arrows and
  the play/pause/back glyphs are drawn with `fillPolygon`.
- Heart rate needs the `Sensor` permission. `Activity.getActivityInfo()` needs
  none but returns null outside an activity. The simulator returns null for both
  until you feed it data under Simulation > Sensors.
- The screen is a circle clipped top and bottom, so the corners lie: at the
  header line only x 30..185 of the 215 is actually visible.
- `Application.Storage` writes to flash. One write per keypress floods the input
  queue, so settings are saved on close.
- `FONT_NUMBER_MILD` (29 px) is smaller than `FONT_LARGE` (32 px).

Timing runs against `System.getTimer()` and never sums ticks, so the display
cannot drift. Between interval rounds the overshoot carries into the next one.

## Layout

```
entry-app/
  ChronoApp.mc      watch-app entry
entry-widget/
  ChronoWidget.mc   widget entry
  WidgetBaseView.mc name, hint, and the store QR
  WidgetDelegate.mc START -> exitTo
source/
  ChronoModel.mc    state: mode, elapsed, laps, duration, rounds, alerts
  MainView.mc       main screen + 100 ms ticker
  MainDelegate.mc   button mapping
  SettingsView.mc   duration and rounds
  AdjustView.mc     shared value-editing base + delegate
  LapsView.mc       lap list
  TimeFormat.mc     time formatting, font fitting
  Layout.mc         screen geometry
tools/
  make_icon.py      launcher icon at any size
```

Nothing is positioned in fixed pixels. Each view stacks its rows from the
screen size and the heights of the fonts it actually uses, and asks `Layout`
how much of a row is on screen. Round and semi-round displays are the same
circle - diameter = width, centre in the middle of the image - so one chord
formula covers both, and a rectangle has no inset. Where the circle leaves a
row too narrow, `Layout.fitRow` slides it towards the middle; on the 735XT,
which is cut off top and bottom before that point, nothing moves.

## The widget

A manifest holds exactly one `<iq:application>` - the compiler rejects a second
- so the widget is a separate target with its own `manifest-widget.xml` and
`widget.jungle`, and its own store entry. The upload page reads the type out of
the `.iq`; there is nothing to choose there.

It is a door, not a second stopwatch. START calls `System.exitTo()` on the
app's manifest id, the system asks for confirmation, and the app takes over.
That is three button presses from the watch face instead of five through the
app list.

Everything else the base view could have done, it may not. Measured on the
device, not assumed: the carousel owns UP, DOWN **and** BACK - a delegate that
returns `true` from `onBack` still gets torn down - so START and a held UP are
all that arrive. `onKey` and `onKeyPressed` never fire at all. A widget is also
killed after a minute without input, which rules out running a countdown there,
and `Application.Storage` is per app, so a stopwatch in the widget could never
be the same stopwatch as the app's. A shortcut has none of these problems.

If the app is not installed, `exitTo` throws - `System.isAppInstalled` does not
exist on this device, so it can only be caught, not asked - and the widget
shows a QR code to the store page instead of a dead end. The URL is fixed, so
`tools/make_qr.sh` draws the code at build time; there is no QR encoder on the
watch and none is needed. 33x33 modules at three pixels each, which is the
smallest that still scans off this screen.

## Other devices

Adding a product to `manifest.xml` is one line, but the device has to be
installed in the SDK Manager first or the build refuses it - loudly, which is
what you want. Each launcher icon size needs its own
`resources-<device>/drawables/`; `tools/make_icon.py` draws one at any size.

The 265 needed no code of its own beyond that. Its five buttons are the
735XT's, so the controls carry over, and the app ignores touch. AMOLED changes
nothing here either: burn-in protection applies to watch faces, not to apps.

Two things are still 735XT-only by choice, not by accident. Newer devices do
have `TONE_*`, and they do deliver key events, so an audible alert and
hold-to-repeat could come back for them alone behind a `has` check.

## Ideas

- Several stored durations instead of one. Held off so far: without text input
  the presets stay nameless numbers.

MIT
