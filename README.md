# Chrono

Stopwatch and interval timer for the Garmin Forerunner 735XT.
Connect IQ watch app, one target device, built from the command line.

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
./run.sh              # build + simulator
./install.sh          # sideload to a mounted watch
./export.sh           # -> bin/chrono.iq for the store
```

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

## Notes on the device

| | |
|---|---|
| Connect IQ | 2.4 |
| Display | 215 × 180, semi-round, MIP, no touch |
| Colors | 4 bpp, fixed 14-color palette, no alpha |
| App memory | 131,072 bytes at runtime |

Things that cost time to find out:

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
source/
  ChronoApp.mc      app entry
  ChronoModel.mc    state: mode, elapsed, laps, duration, rounds, alerts
  MainView.mc       main screen + 100 ms ticker
  MainDelegate.mc   button mapping
  SettingsView.mc   duration and rounds
  AdjustView.mc     shared value-editing base + delegate
  LapsView.mc       lap list
  TimeFormat.mc     time formatting, font fitting
```

Vertical positions are constants at the top of `MainView.mc`, derived from font
heights measured in the simulator.

## Ideas

- Several stored durations instead of one. Held off so far: without text input
  the presets stay nameless numbers.

MIT
