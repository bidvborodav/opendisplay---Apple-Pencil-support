# Design

## Context

- The spike proved scripted fingers on a display of its own. Not yet proven: a display that OpenDisplay streams, real fingers, and the delay.
- `Mac/InputInjector.swift` turns `touch` and `scroll` into mouse events. `MacSender` makes a new injector whenever the display starts or resumes.
- On the iPad, `VideoView` holds a press back for 0.12 seconds or 10 points, because a second finger may turn it into a scroll. Native touch needs neither.
- A restricted entitlement without a matching profile stops a program from launching. The development profile lists single Macs.
- WindowServer died seven times on this Mac between 24 and 27 December. Six were a macOS freeze around display changes. In the seventh, on 27 December, it crashed while announcing a change of input devices, just after one was registered. No OpenDisplay display existed then, and the spike had last run the day before. The cause is unknown.

## Goals / Non-Goals

**Goals:** a trial that answers whether native touch is better than today on a real stream, in a form that can ship later.

**Non-Goals:** gesture rules of our own. macOS decides what a touch does.

## Decisions

**1. The entitlement lives in a helper, never in the app.** If the profile is missing or expired, only the helper fails to start and the app falls back. `TouchHelper/` starts from the spike's `TouchReport` and `TouchScreen`. It is a small app bundle, because only a bundle can hold a profile. *Alternative:* the entitlement on the app itself. One bad profile would stop OpenDisplay from opening.

**2. The app starts the helper as a child and talks through its standard input.** One process per display. The helper gets the display's UUID as an argument, then one line per set of fingers. When the input closes, for any reason, it lifts all fingers and exits, and macOS removes the device with it. *Alternative:* an XPC service. It needs more parts for the same result. A child may also use the app's permission instead of needing its own entry; `--preflight-screen` already relies on this for Screen Recording. Task 2.2 tests it for this permission.

**3. The messages follow #494.**

```json
{"type":"touchConfig","enable":true}
{"type":"touches","contacts":[{"id":7,"x":0.42,"y":0.77}],"t":1767000000000}
```

`contacts` lists the fingers that are down; one that is missing has lifted. `cancelled` (optional, true) goes with an empty list when the system ended the gesture. `id` is any whole number; the sender maps it to one of the ten places in the HID report. `t` is optional and works as in `touch`. A full list repairs itself if one is dropped. *Alternative:* the fields of #545. They add a phase that the list already implies.

**4. A message switches it on, not `pv`.** `welcome` goes out before the display exists, and the touch screen can fail later. `touchConfig` can be sent again at any time. The receiver switches only when no finger is down, so a gesture never mixes both ways.

**5. "Ready" needs a sign from macOS.** A touch screen that exists but is not bound to the display would leave the person with dead fingers. `NSScreen.touchCapabilities` is public since macOS 27; task 1.2 checks whether it turns to `multiTouch` for our display. If it does not, the change stops for a decision, because the log line from the spike is not something an app should depend on. After the sign the helper waits one second, as in the spike.

**6. `TouchSink` owns the touch screen of one display.** It follows the display, not the connection: fewer devices come and go, which matters for the risk below.
- Start: after the display is up and capture runs, on macOS 27.4 or later, in extend mode.
- Resize or rotation: lift the fingers first. Keep the device if the display's UUID is the same, or else replace it.
- Connection lost or replaced: lift the fingers, keep the device, send `touchConfig` again after the next `hello`.
- End, sleep, renumbering: lift, close the input, wait up to 2 seconds for the helper to exit, then release the display.
- Helper gone: send `enable` false. No second attempt in the same session.

**7. On the iPad, native touch goes around today's gesture code.** While it is on, the two-finger pan recognizer is disabled, since it could cancel the touches. No hold, no slop, no predicted positions. `.indirectPointer` and Apple Pencil keep their paths.

**8. Small additions in `MacSender`.** `touches` counts as proof that a device is awake, runs `checkInput()`, and feeds the existing delay measurement.

## Risks / Trade-offs

- [WindowServer crashes when an input device comes or goes, as it may have on 27 December] → one device per display instead of one per connection; every run with a touch screen is agreed with the person first; any WindowServer death during the trial stops it and is added to the crash record.
- [Taking the device away just before the display makes the known freeze more likely] → the capture stops first, as today, then the device goes, then the display. Task 1.4 repeats this order ten times before any app code exists.
- [A malformed UUID crashes WindowServer] → the check from the spike stays in the helper.
- [Apps that do not know touch behave differently] → AppKit turns taps and pans into clicks and scrolls for them, says Apple's TN3212. Apps with their own event handling, such as grandMA3 (#310), are tried in the trial, not promised.
- [Apple refuses the entitlement for distribution] → the feature stays for developers. Nothing in the app depends on it.
- [#545 is merged first] → rename the message before this one is proposed upstream.

## Migration Plan

Additive and off by default. To go back, start without `-nativeTouch YES`. A build without the helper behaves like today.
