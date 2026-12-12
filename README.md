# Chrono

Stopwatch and interval timer for the Garmin Forerunner 735XT and 265 - a
Connect IQ watch app, plus a companion widget that hands its running clock
over to the app.

In the store:
[**app**](https://apps.garmin.com/apps/497be98e-42f6-4bc6-a0c2-0a9a9c76f0ed) ·
[**widget**](https://apps.garmin.com/apps/8d634525-28cf-4b96-8a6b-0e88274a17a9)
(735XT only). Two installs, because a watch app and a widget cannot share one
store entry.

| Chrono | Timer | Interval | Settings | Widget |
|---|---|---|---|---|
| ![Chrono](docs/screen-chrono.png) | ![Timer](docs/screen-timer.png) | ![Interval](docs/screen-interval-work.png) | ![Settings](docs/screen-interval-settings.png) | ![Widget](docs/screen-widget.png) |

## Using it

Four pages, cycled with UP. **Chrono** counts up with laps, **Timer** counts one
duration down, **Interval** alternates work and rest for a number of rounds,
**About** holds the version and a code for the widget.

| Button | Chrono | Timer | Interval | About |
|---|---|---|---|---|
| START | start · pause · resume | ← | ← | - |
| UP | → Timer | → Interval | → About | → Chrono |
| DOWN | lap list | settings | settings | widget code |
| BACK | lap · reset · exit | reset · exit | reset · exit | exit |

In settings, UP/DOWN change the focused field and START moves to the next one;
BACK saves and closes. Minutes step by 1, seconds by 5. Rounds count work
phases, and the last has no rest after it - set 0 for endless. Two buzzes
between rounds, three at the end; every alert is vibration, which is what this
watch has.

Each page keeps its own state, so paging only changes the view and a running
timer still alerts from behind another page. Leaving the app stops everything:
a watch app is killed on exit.

The widget is the stopwatch alone, two presses from the watch face instead of
five. START cycles start, stop, start over. Holding UP hands the running clock
to the app, where you get laps and a pause you can resume.

## Building it

The build needs a developer key, which stays out of the repo:

```bash
mkdir -p ~/.Garmin
openssl genrsa -out ~/.Garmin/developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -nocrypt \
    -in ~/.Garmin/developer_key.pem -out ~/.Garmin/developer_key
```

```bash
./build.sh  [--widget]   # -> bin/*.prg
./run.sh    [--widget]   # build + simulator
./export.sh [--widget]   # -> bin/*.iq for the store
./install.sh             # sideload to a mounted watch
```

`DEVICE=fr265 ./run.sh` picks the target; `export.sh` always builds every
product in the manifest. `DEVELOPER_KEY` overrides the key path, and the SDK
comes from `current-sdk.cfg`, so switching versions in the SDK Manager is
enough. WebStorm picks up `.run/` by itself; register `*.mc` under Settings >
Editor > File Types to get highlighting. `APP_VERSION` in `MainView.mc` is kept
in step with the manifest by hand - the API cannot read it back.

Without a data cable, `export.sh` is the way onto the watch: upload the `.iq`
to the [developer dashboard](https://apps.garmin.com/developer/dashboard),
leave it unpublished, open the app's dashboard link on your phone, install from
Connect IQ.

```
entry-app/
  ChronoApp.mc      entry, accepts a handed-over run
  ChronoModel.mc    mode, elapsed, laps, duration, rounds, alerts
  MainView.mc       main screen + 100 ms ticker
  AppMainView.mc    fills in the detail hook MainView leaves empty
  MainDelegate.mc   button mapping
  SettingsView.mc   AdjustView.mc   LapsView.mc   QrView.mc
entry-widget/
  ChronoWidget.mc   entry, hand-over bookkeeping
  WidgetRun.mc      the stopwatch: running, started at, accumulated
  WidgetView.mc     its own screen, two-line title, 100 ms ticker
  WidgetDelegate.mc START runs it, held UP hands it over
source/
  TimeFormat.mc     Layout.mc   Icons.mc   Handover.mc
tools/
  make_icon.py      make_qr.sh
```

## How the two fit together

A manifest holds exactly one `<iq:application>` - the compiler rejects a second
- so the widget is its own target with `manifest-widget.xml`, `widget.jungle`
and its own store entry. `source/` holds only what both sides need; everything
else belongs to one of them.

Sharing more than that was the mistake worth writing down. The widget first
inherited `MainView` and `ChronoModel` and so carried the entire app - four
modes, laps, settings, the alert machinery, a `Sensor.getInfo()` every 100 ms -
to run a stopwatch. On the watch that showed as three seconds between the
button and the screen.

| | `.prg` | `.iq` |
|---|---|---|
| inheriting from the app | 139,308 | 67,843 |
| one storage key, deferred | 129,260 | 56,355 |
| own view and own state | 111,836 | 37,562 |

An empty CIQ widget already measures around 93 kB of `.prg`, so what is left is
the runtime, not the code.

**Two inputs, measured rather than assumed.** A widget gets START and held UP.
UP, DOWN and BACK belong to the carousel; returning `true` from `onBack` does
not keep the widget alive, and `onKey`/`onKeyPressed` never fire at all.

**It is torn down after a minute.** The run goes to storage and is rebuilt on
the next launch - one key rather than four, written 1.2 s after the last change
so a burst of presses costs one write, skipped when nothing is dirty, flushed
on teardown. This sits on the button path, and flash is slow.
`System.getTimer()` counts from boot rather than from app start, so the rebuild
is exact: 37303 ms stored, 37303 ms restored across a kill.

**The hand-over runs one way.** Holding UP calls `System.exitTo()` with the run
in the intent's dictionary, where it arrives in the app's `onStart(state)`; the
same boot-based clock makes it seamless. `Application.Storage` is per app, so
there is no channel back - the widget gives its run away rather than keep a
copy that would go stale. Whether the user confirmed the jump is not
observable, so a hand-over is recognised by an `onStop()` within
`HANDOVER_WINDOW_MS` of the call. A heuristic, and it errs towards keeping the
run.

**Each points at the other.** If the app is missing, `exitTo` throws - there is
no `System.isAppInstalled` on this device - and the widget shows a QR code to
the store rather than a dead end. The app returns the favour on About > DOWN.
Both codes are drawn at build time by `tools/make_qr.sh`, and each variant
ships only the other's, through `app-res/` and `widget-res/` in the two
jungles. The bitmap costs 7264 bytes and is loaded only while its page is open.

A widget may not record an activity: for type `widget` the manifest validator
rejects `Fit`, `FitContributor`, `ActivityControl`, `PersistedLocations` and
`Notifications`. It may still write storage, properties, vibration, backlight,
web requests and background events - and it may *read* the activity world with
no permission at all, including `Activity.Info.timerState` (off 0, paused 2,
on 3), which is how a widget can tell that a real activity is recording. This
one ends up asking for nothing.

## What the 735XT taught us

| | 735XT | 265 |
|---|---|---|
| Connect IQ | 2.4 | 5.2 |
| Display | 215 × 180 semi-round MIP | 416 × 416 round AMOLED |
| Colors | 4 bpp, 14 fixed, no alpha | 16 bpp |
| App memory | 131,072 | 786,432 |
| Buttons | enter, up, down, menu, esc | the same five, plus touch |

The 735XT is the tight one, so it sets the rules:

- **No key events.** `onKeyPressed`/`onKeyReleased` fire in the simulator but
  not on the watch, so hold-to-accelerate cannot work. Step sizes are per field
  instead.
- **No tones.** The API has no `TONE_*` symbols here.
- **No icon font**, and no way to draw the system status bar. The arrows and
  the play/pause glyphs are `fillPolygon`.
- **The corners lie.** The screen is a circle clipped top and bottom: at the
  header line only x 30..185 of the 215 is actually visible.
- **Flash writes are felt**, and the simulator does not reproduce the latency.
- **`FONT_NUMBER_MILD` (29 px) is smaller than `FONT_LARGE` (32 px).**
- **Intent arguments must be a `Dictionary`.** `null` raises "Expected
  Dictionary" though the documentation calls it allowed - and a blanket `catch`
  will report that as "app not installed".
- **Heart rate needs `Sensor`.** `Activity.getActivityInfo()` needs none but
  returns null outside an activity; the simulator returns null for both until
  you feed it data under Simulation > Sensors.

Nothing is positioned in fixed pixels. Each view stacks its rows from the
screen size and the fonts it uses, and asks `Layout` how much of a row the
circle leaves; round and semi-round displays are the same circle, so one chord
formula covers both. Timing runs against `System.getTimer()` and never sums
ticks, so the display cannot drift.

Adding a device is one line in `manifest.xml` plus a launcher icon under
`resources-<device>/drawables/` (`tools/make_icon.py` draws any size) - but the
device must be installed in the SDK Manager or the build refuses, loudly. The
265 needed nothing beyond that: same five buttons, touch ignored, and burn-in
protection applies to watch faces, not to apps. Tones and key events do exist
on newer devices and could come back for them behind a `has` check.

Still open: several stored durations instead of one. Without text input the
presets would stay nameless numbers.

MIT
