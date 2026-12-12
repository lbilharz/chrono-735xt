# Chrono

Stopwatch and interval timer for the Garmin Forerunner 735XT and 265.
Connect IQ watch app, plus a stopwatch widget for the 735XT that hands its run
to the app, built from the command line.

In the Connect IQ store:
[**app**](https://apps.garmin.com/apps/497be98e-42f6-4bc6-a0c2-0a9a9c76f0ed) ·
[**widget**](https://apps.garmin.com/apps/8d634525-28cf-4b96-8a6b-0e88274a17a9)
(735XT only). The two install separately; a watch app and a widget cannot share
a store entry.

| Chrono | Timer | Interval | Settings |
|---|---|---|---|
| ![Chrono](docs/screen-chrono.png) | ![Timer](docs/screen-timer.png) | ![Interval](docs/screen-interval-work.png) | ![Settings](docs/screen-interval-settings.png) |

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

Four pages, cycled with UP: **Chrono** counts up with laps, **Timer** counts
one duration down, **Interval** alternates work and rest for a number of
rounds, and **About** carries the version and a code for the widget.

| Button | Chrono | Timer | Interval | About |
|---|---|---|---|---|
| START | start / pause / resume | ← | ← | - |
| UP | → Timer | → Interval | → About | → Chrono |
| DOWN | lap list | settings | settings | widget code |
| BACK | lap · reset · exit | reset · exit | reset · exit | exit |

The widget is the stopwatch alone, two presses from the watch face. It writes
CHRONO / WIDGET above the clock so the two cannot be mistaken for each other,
and it shows neither heart rate nor battery - the app has those. START cycles
start, stop, start over; a pause you can resume needs a second button, and that
is what the app is for. Holding UP hands the running clock to the app and
follows it there.

| Button | Widget |
|---|---|
| START | start · stop · start over |
| UP held | → app, carrying the run |
| UP · DOWN · BACK | the carousel's, never ours |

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
- `Application.Storage` writes to flash, and it is slow enough to be felt. One
  write per keypress floods the input queue, so settings are saved on close;
  the widget's run went to four keys per press at first, which put three
  seconds between the button and the screen. It is one key now, and deferred.
  The simulator does not reproduce any of this - flash latency only exists on
  the watch.
- `FONT_NUMBER_MILD` (29 px) is smaller than `FONT_LARGE` (32 px).
- Intent arguments must be a `Dictionary`. Passing `null` raises "Expected
  Dictionary" here, though the documentation calls null allowed - and a blanket
  `catch` will happily report that as "app not installed".

Timing runs against `System.getTimer()` and never sums ticks, so the display
cannot drift. Between interval rounds the overshoot carries into the next one.

## Layout

```
entry-app/
  ChronoApp.mc      watch-app entry, accepts a handed-over run
  ChronoModel.mc    state: mode, elapsed, laps, duration, rounds, alerts
  MainView.mc       main screen + 100 ms ticker
  AppMainView.mc    fills in the detail hook MainView leaves empty
  MainDelegate.mc   button mapping
  SettingsView.mc   duration and rounds
  AdjustView.mc     shared value-editing base + delegate
  LapsView.mc       lap list
  QrView.mc         the widget's store code
entry-widget/
  ChronoWidget.mc   widget entry, hand-over bookkeeping
  WidgetRun.mc      the stopwatch: running, started at, accumulated
  WidgetView.mc     its own screen, two-line title, 100 ms ticker
  WidgetDelegate.mc START runs it, held UP hands it over
source/
  TimeFormat.mc     time formatting, font fitting
  Layout.mc         screen geometry
  Icons.mc          the drawn glyphs
  Handover.mc       the keys the two ends agree on
tools/
  make_icon.py      launcher icon at any size
  make_qr.sh        both store codes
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

The two targets share very little. `source/` holds four small modules - time
formatting, geometry, glyphs, and the hand-over keys - and everything else
belongs to one side or the other. The widget began by inheriting `MainView` and
`ChronoModel`, which bought it the entire app for a stopwatch: four modes, laps,
settings, the alert machinery, a `Sensor.getInfo()` every 100 ms. `WidgetRun` is
eighty lines instead and `WidgetView` draws its own screen. That cut the `.iq`
nearly in half and took the `Sensor` permission with the heart rate, so the
widget's store entry now asks for nothing at all.

| | `.prg` | `.iq` |
|---|---|---|
| inheriting from the app | 139,308 | 67,843 |
| after the write fixes | 129,260 | 56,355 |
| standalone | 111,836 | 37,562 |

What is left is the runtime. An empty CIQ widget already measures around 93 kB
of `.prg`, so a few tenths of a second before the first frame are not ours to
remove. The carousel's own widgets are not CIQ apps and start no virtual
machine; they will always come into view faster.

A widget's main view gets two inputs, measured on the device rather than
assumed: START, and UP held. UP, DOWN and BACK belong to the carousel, and
returning `true` from `onBack` does not keep the widget alive. `onKey` and
`onKeyPressed` never fire at all. So START runs the clock, and the hold is the
way out - spending START on anything else would defeat the point of a widget.

A widget is torn down after a minute without input, which is why the run goes
to storage and is rebuilt on the next launch. How it is written matters more
than it sounds, because this sits on the button path: one key rather than four,
written 1.2 s after the last change so a burst of presses costs one write, and
skipped when a dirty flag says nothing changed - which is what makes paging
away free. A hand-over or a teardown flushes whatever is still pending.
`System.getTimer()` counts from boot rather than from app start, so this is
exact: 37303 ms stored, 37303 ms restored across a kill. A countdown cannot be
carried the same way - while the widget is dead nothing vibrates, so its alarm
would simply not happen - which is why the widget is the stopwatch alone.

Holding UP calls `System.exitTo()` with the run in the intent's dictionary,
where it arrives in the app's `onStart(state)`. The same boot-based clock makes
the hand-over seamless. `Application.Storage` is per app, so this is the only
channel there is, and it runs one way: the app can never tell the widget
anything back. The widget therefore gives its run away rather than keep a copy
that would go stale.

Whether the user confirmed the jump is not observable - on "yes" the widget is
torn down, on "no" it just keeps running - so a hand-over is recognised by an
`onStop()` within `HANDOVER_WINDOW_MS` of the call. That is a heuristic. It
errs towards keeping the run, because a lost measurement annoys more than a
stale number.

If the app is not installed, `exitTo` throws - `System.isAppInstalled` does not
exist on this device, so it can only be caught, not asked - and the widget
shows a QR code to the store page instead of a dead end. The URL is fixed, so
`tools/make_qr.sh` draws the code at build time; there is no QR encoder on the
watch and none is needed. 33x33 modules at three pixels each, which is the
smallest that still scans off this screen.

The app points back the same way: About > DOWN shows a code for the widget's
store page. Each variant only carries its own code, through `app-res/` and
`widget-res/` in the two jungles, and `MainView` reaches it through an
`onOpenDetail()` hook that `AppMainView` fills in. The bitmap costs 7264 bytes
and is loaded only while its page is open - measured at 37696 of 126792 bytes
with the whole stack live.

About is a fourth entry in the mode cycle with a run state that stays idle
forever. That sounds wasteful and saves every special case: `poll()` only ever
touches the timer and the interval, `anyRunning()` finds nothing there, and
`targetMs()` returns zero. Only START and DOWN needed a guard.

`APP_VERSION` in `MainView.mc` is kept in step with the manifest by hand; the
API cannot read it back.

### What a widget may not do

The manifest validator is the authority, and it rejects five permissions for
app type `widget`: `Fit`, `FitContributor`, `ActivityControl`,
`PersistedLocations` and `Notifications`. So a widget cannot record an
activity - `ActivityRecording` needs `Fit` - nor write anything else into the
fitness record. It may still write plenty: storage, properties, vibration and
backlight, web requests, background events. And it may *read* the activity
world without any permission at all, including `Activity.Info.timerState`
(off 0, paused 2, on 3), which is how a widget can tell that a real activity
is recording.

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
