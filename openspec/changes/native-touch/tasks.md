# Tasks

**Every task marked (touch screen) needs the person's go-ahead right before it: work saved, OpenDisplay ready, hands off the mouse.** After a WindowServer death, pause and compare the report with `docs/crashes/windowserver.md` (only on this Mac, not in git). A crash in device or touch code (kind C) fails the gate. The known freeze (kind A) does not; the person decides. After a failed gate, write down the result and ask how to go on.

## 1. Gate: a display that OpenDisplay streams

Uses the spike's test app and its permission, both still needed. No app code yet.

- [x] 1.1 (touch screen) Run the spike with `--run --display <id>` on the display of a connected iPad; verify by its log that checks 1 to 3 pass there too, and by picture that the window buttons grow
- [x] 1.2 (touch screen) Add the display's `touchCapabilities` to the spike's log, before, during and after the device; verify that it changes to `multiTouch` and back
  It does, but only for a newly started process. See decision 5.
- [x] 1.3 (touch screen) Add an option that keeps the device for 30 seconds, then rotate the iPad while the device exists; verify whether the display's UUID stays the same and touch still lands under the finger
- [x] 1.4 (touch screen) Add an option that makes and removes the device five times on one display, which stays up and goes once at the end; verify that WindowServer keeps its process ID
- [x] 1.5 Add the results to `research/native-touch-2026-12-26/README.md`; verify that each claim points to a saved log or picture

## 2. Gate: the helper

- [x] 2.1 Add `TouchHelper/` from the spike's report and device code, with one line of input per set of fingers; verify with unit tests for the lines, the map from ids to places, an eleventh finger, a UUID that is refused, the answers `ready` and `failed`, and `--check`
- [x] 2.2 Sign it with its profile, put it in OpenDisplay One Debug through `run.sh one`, sign the app after it with the same requirement as before, and start the helper as a child; verify that OpenDisplay One keeps its permissions, and that `CGPreflightPostEventAccess` is true in the helper, with an entry for OpenDisplay One only. If it needs its own entry, ask the person before going on
  It needs no entry of its own. The capability "HID Virtual Device (development)" has to be turned on once for its App ID, by the account holder.
- [ ] 2.3 Verify that the app opens and streams without the helper, and with a helper whose profile is missing
  Opening is verified: without a profile macOS ends the helper with signal 9, and the app goes on. Streaming is still open.
- [x] 2.4 (touch screen) End the app with `kill -9` while the device exists; verify with `ioreg` that the device is gone
  On the iPad's display, 28 December: `ready` after 1.4 seconds, `--check` said yes, and helper and device were gone within 0.6 seconds.

## 3. The messages

- [x] 3.1 Describe `hello.touches`, `touchConfig` and `touches` in `PROTOCOL.md`; verify that the fields match #494
- [x] 3.2 iPhone and iPad: announce `touches` in `hello` and send every finger while native touch is on, as in decisions 4 and 7; verify with unit tests for ids, the last lift, a mode change with a finger down, the pen, a trackpad, and leaving the foreground
- [ ] 3.3 Verify that the iPad app and both Mac receivers build, and that touch and scroll are unchanged against a sender without `touchConfig`
  All build. The check against an older sender needs the iPad.

## 4. The sender

- [x] 4.1 Add `Mac/TouchSink.swift` with the life cycle from decision 6 behind `-nativeTouch YES`; verify with unit tests and a stand-in for the helper: ready, failed, resize, connection lost, end, a helper that dies during a write, one that stops reading, and a receiver without `touches`
- [x] 4.2 Connect it in `MacSender`, with the additions from decision 8; verify that all unit tests pass and that both Mac apps build
- [ ] 4.3 Verify against a fake receiver that no helper starts and no `touchConfig` is sent without the option, and with it when `hello` has no `touches`
  The rule has unit tests. The check with the real app waits for the trial, since it makes a display.

## 5. Trial with real fingers

- [ ] 5.1 (touch screen) On the iPad and on an iPhone over the cable: tap, drag, scroll, pinch, rotate, hold a window button, and two hands, in Finder, Safari, Preview and Maps; verify each against the spec and note what differs from Sidecar on the same iPad
  Begun 2026-12-28, iPad Pro 11-inch over Wi-Fi: the person tried it with real fingers and reported "worked", without
  a result for each gesture. Log: native touch on 13:07:02 to 13:12:40 at least; three rotations, each off and on
  again with the same helper; `inp50` 4 to 6 ms in the last 25 samples; WindowServer kept its process. Open: an iPhone, two hands, the
  comparison with Sidecar.
  On an iPhone 16 Pro over the cable, native touch came on at 14:01:17 the same day; the gestures are not reported one by one.
  Reported with iPad and iPhone connected together: each display is independent. Touch on both and the mouse on the Mac's own
  screen work side by side, and none takes control from the others. Not reachable by touch: the Dock and a keyboard (change `touch-sidebar`).
  Then, reported on the iPad: scroll, pinch and drag work. Gestures with several fingers (Spotlight) are hard, and in full screen the
  hidden menu bar and header almost never come back. Likely cause, not measured: iPadOS takes the edge swipes and the
  gestures with four and five fingers. The app now defers the edge swipes (decision 9).
  Tried on the iPad, by the person's report: Spotlight and Mission Control work with the iPad's gestures for four and five
  fingers turned off. With the home indicator hidden, Notification Center and Control Center still won at the top edge.
  With it visible they stay away, and the header in full screen appears and can be used.
- [ ] 5.2 (touch screen) Film the start of a drag, a long press and a tap at 240 fps, with and without native touch, over cable and Wi-Fi, and log the helper's own time from line to report. `inp50` and `inp95` cannot decide this: they start after the iPad's hold and end before the helper. Verify with ten takes of each
- [x] 5.3 (touch screen) Lock the iPad, pull the cable during a drag, rotate during a hold, and quit the app; verify that no finger stays down and that WindowServer keeps running
  Begun 2026-12-28: cable to Wi-Fi and back, native touch came back within 0.1 seconds each time, and WindowServer kept its process.
  The person reported that connecting and disconnecting worked.
  Then on the iPad, asked to do each with a finger down: two unplugs (13:54:09 and 13:54:22), a lock (13:54:27, awake 13:54:35) and
  two rotations (13:54:42 and 13:54:47). The person reported that it works. The log can't show the finger. Native touch came back
  after each, and WindowServer kept its process. Quitting: the force quit of the Mac app is task 2.4; the app on the iPad was closed
  at 13:42, and the session and the helper ended.
- [ ] 5.4 Write the result with a recommendation: continue, change or stop; verify that each number points to a log

## Workflow follow-up

- Only the account holder can ask Apple for the distribution entitlement. A release build waits for it.
- After a pass, separate changes: on by default with words in the interface, release signing, Android.
- Clean up the spike (its task 4.2) and archive it once group 2 has passed.
- Ask the person before posting on #554, #494 or #545.
