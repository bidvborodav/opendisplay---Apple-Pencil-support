# Tasks

No task before 3.2 creates a touch screen. A failed gate ends the spike with a result: go to 4.1.

## 1. Test app

- [x] 1.1 Add `tools/touch-spike/project.yml`, `Info.plist` settings, entitlements and `build.sh`, which finds the paid team as `sign.sh` does; verify that no team ID is in `git grep`, and that the root project is unchanged
- [x] 1.2 Add the report descriptor and the packing of contacts; verify with `--selftest`, which needs no device: report sizes, ids in empty slots, a lift that keeps its position, limits of x and y
- [x] 1.3 Add the virtual display, the test window with a button and gesture recognizers, and the log file; verify with `--control`, which makes no touch screen: the window is on the virtual display, checks 2 and 3 report fail, and the display is gone after the end
- [x] 1.4 Add the touch screen with the order, the UUID check, the teardown and the watchdog from `design.md`; verify that it builds and that `--selftest` refuses a malformed UUID
- [x] 1.5 Describe the options and the risk in `tools/touch-spike/README.md`; verify that each command runs as written

## 2. Gate: signature

- [x] 2.1 Create the App ID, the capability and the profile; verify that `codesign -d --entitlements -` and the embedded profile both show `com.apple.developer.hid.virtual.device`, and that the app opens
- [x] 2.2 Commit and push

## 3. Runs, with the person

- [x] 3.1 Gate: the person adds the app under System & App Protection Override with "Override System Protections" and reopens it; verify that `CGPreflightPostEventAccess` is true
- [x] 3.2 Gate: the person has saved their work, quit OpenDisplay One and agreed; create the touch screen without any finger; verify that the device is not nil and that it disappears after the end
- [x] 3.3 Check 1; verify that the log shows "digitizer attached" with the UUID of the virtual display
- [x] 3.4 Checks 2 and 3 with one finger, then a pinch with two; verify by event types, the button's action and a pointer that stays, against the control run
- [x] 3.5 Check 4 in the test window and in TextEdit; verify by the frame of the close button and a picture before and during the hold
  The button's frame does not change; macOS draws the enlarged one in a window of its own.
- [x] 3.6 Repeat 3.3 to 3.5 twice; verify that all three runs agree, or note how they differ
  Run 1 measured check 4 only by a picture of the window; runs 2 and 3 agree in full. See the result.

## 4. Result

- [x] 4.1 Write `research/native-touch-2026-12-26/README.md` with the build number, a pass or fail with evidence per check, what was not tested, and a recommendation; verify that each claim points to a line of a saved log or a picture
- [x] 4.2 (after group 2 of `native-touch`, which still uses the app) Remove what the spike left: the app and its permission entry; verify that no virtual touch screen is listed by `ioreg`
  Source and builds removed on 29 December; the source stays in the tag `milestone/native-touch-ipad-2026-12-28`. The permission entry is the person's to remove

## Workflow follow-up

- Ask the person before posting the result on issue #554.
- After a pass, propose the feature as its own change: `TouchSink`, the `contacts` message and the helper app.
- Archive this change.
