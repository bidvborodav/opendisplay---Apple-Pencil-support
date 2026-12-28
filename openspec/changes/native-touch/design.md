# Design

## Context

- The spike proved scripted fingers, on a display of its own and on an iPad that OpenDisplay streams. Not yet proven: real fingers, and the delay.
- `Mac/InputInjector.swift` turns `touch` and `scroll` into mouse events. `MacSender` makes a new injector whenever the display starts or resumes.
- On the iPad, `VideoView` holds a press back for 0.12 seconds or 10 points, because a second finger may turn it into a scroll. Native touch needs neither.
- A restricted entitlement without a matching profile stops a program from launching. The development profile lists single Macs.
- WindowServer died seven times on this Mac between 24 and 27 December. Six were a macOS freeze around display changes. In the seventh, on 27 December, it crashed while announcing a change of input devices, just after one was registered. No OpenDisplay display existed then, and the spike had last run the day before. The cause is unknown.

## Goals / Non-Goals

**Goals:** a trial that answers whether native touch is better than today on a real stream, in a form that can ship later.

**Non-Goals:** gesture rules of our own. macOS decides what a touch does.

## Decisions

**1. The entitlement lives in a helper, never in the app.** If the profile is missing or expired, only the helper fails to start and the app falls back. `TouchHelper/` starts from the spike's `TouchReport` and `TouchScreen`. It is a small app bundle, because only a bundle can hold a profile. *Alternative:* the entitlement on the app itself. One bad profile would stop OpenDisplay from opening.

**2. The app starts the helper as a child and talks through pipes.** One process per display. The helper gets the display's UUID as an argument, then one line per set of fingers. It answers with `ready` or `failed`. When its input closes, for any reason, it lifts all fingers and exits, and macOS removes the device with it. *Alternative:* an XPC service. It needs more parts for the same result. A child also uses the app's permission. Measured on macOS 27.4: started by OpenDisplay One Dev the helper may post input, started from a terminal it may not, and macOS names OpenDisplay as the responsible app. So the person adds no second entry.

The helper must never harm the app. Writing to a dead helper raises SIGPIPE, which would end OpenDisplay, so the pipe has it switched off, and a failed write means "helper gone". Writes never wait: when the pipe is full, a newer set of fingers replaces the one that waits, unless that one lands or lifts a finger. A helper that leaves the pipe full for one second is ended.

**3. The messages follow #494.**

```json
{"type":"touchConfig","enable":true}
{"type":"touches","contacts":[{"id":7,"x":0.42,"y":0.77}],"t":1767000000000}
```

`contacts` lists the fingers that are down; one that is missing has lifted. `cancelled` (optional, true) goes with an empty list when the system ended the gesture. `id` is any whole number; the sender maps it to one of the ten places in the HID report. `t` is optional and works as in `touch`. A full list repairs itself if one is dropped. *Alternative:* the fields of #545. They add a phase that the list already implies.

**4. `hello` says that the receiver can, a message says when.** `hello.touches` is a plain optional field, like `cursorPort`. Without it the sender would make a touch screen for every device, also for those that never use one. `pv` stays, because `welcome` goes out before the display exists, and the touch screen can fail later. `touchConfig` can be sent again at any time. The receiver switches only when no finger is down, so a gesture never mixes both ways.

**5. "Ready" needs a sign from macOS.** A touch screen that exists but is not bound to the display would leave the person with dead fingers. `NSScreen.touchCapabilities` is public since macOS 27 and turns to `multiTouch` for our display. Measured: a process that already runs keeps the old answer, a new one is right at once. So the helper starts itself again with `--check <UUID>`, a short run that only reads the value, as `--preflight-screen` does for Screen Recording. It repeats this for up to 3 seconds and reports `failed` otherwise. After the sign the helper waits one second, as in the spike, and reports `ready`.

**6. `TouchSink` owns the touch screen of one display.** It follows the display, not the connection: fewer devices come and go, which matters for the risk below.
- Start: after the display is up and capture runs, on macOS 27.4 or later, in extend mode, when `hello` announced `touches`.
- Resize or rotation: send `enable` false, lift the fingers, and send `true` when the picture is back. The device stays, since the display keeps its UUID (measured in both rotations). A new display gets a new device.
- Connection lost or replaced: lift the fingers, keep the device, send `touchConfig` again after the next `hello`.
- End, sleep, renumbering: lift, close the input, and release the display once the helper has exited; after 2 seconds it is ended by force. `stop()` must not wait for this. It already keeps the display until the capture has stopped (`keep(_:until:)`), and keeps it for the helper's exit in the same way.
- Helper gone: send `enable` false. No second attempt in the same session.

**7. On the iPad, native touch goes around today's gesture code.** While it is on, the two-finger pan recognizer is disabled, since it could cancel the touches. No hold, no slop, no predicted positions. `.indirectPointer` and Apple Pencil keep their paths.

**8. Small additions in `MacSender`.** `touches` counts as proof that a device is awake, runs `checkInput()`, and feeds the existing delay measurement.

**9. Swipes from the edges go to the Mac first.** macOS has touch gestures from the edges, and iPadOS would take them. While native touch is on, the app asks iPadOS to defer its own (`defersSystemGestures`, iOS 16): the first swipe goes to the Mac, a second one to the iPad. The home indicator stays visible meanwhile: with it hidden, the iPad still took the swipes (tried on the iPad). Gestures with four and five fingers can't be deferred by an app; the person can turn them off in the iPad's settings. Sidecar has the same conflict and offers a choice ("Use System Gestures with"), and a button for the menu bar in full screen.

## Risks / Trade-offs

- [WindowServer crashes when an input device comes or goes, as it may have on 27 December] → only for receivers that use it, and one device per display instead of one per connection; every run with a touch screen is agreed with the person first; after any WindowServer death the trial pauses, and the report is compared with the crash record. A crash in device or touch code fails the gate.
- [Taking the device away just before the display makes the known freeze more likely] → the display goes last, after both the capture and the device have ended. A freeze of the known kind says nothing about touch by itself. The person then decides whether to go on.
- [A malformed UUID crashes WindowServer] → the check from the spike stays in the helper.
- [Apps that do not know touch behave differently] → AppKit turns taps and pans into clicks and scrolls for them, says Apple's TN3212. Apps with their own event handling, such as grandMA3 (#310), are tried in the trial, not promised.
- [Apple refuses the entitlement for distribution] → the feature stays for developers. Nothing in the app depends on it.
- [#545 is merged first] → rename the message before this one is proposed upstream.

## Migration Plan

Additive and off by default. To go back, start without `-nativeTouch YES`. A build without the helper behaves like today.
