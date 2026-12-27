# Permission guidance for macOS 27.3+

## Problem
- macOS 27.3 split the old Accessibility pane. Apps that control the Mac now live in
  **System & App Protection Override**; **Accessibility** is for assistive technology only.
- Third-party measurements on 27.3 beta 2 (CapSoftware/Cap#4424) show the permission
  prompts no longer appear, so "Grant…" does nothing. Not measured by us on 27.4.
- The app names the wrong pane and gives no steps.

## Change
1. `Mac/PermissionPolicy.swift` (pure, unit tested): per macOS version, the pane name,
   whether to show a prompt button, and the steps. State: granted / missing / lost
   (granted before, not now).
2. Sender panel: missing permissions move to the top, with steps.
3. Mac receiver panel: same wording for its Accessibility row.
4. Status strings and docs that name the wrong pane.

## Not doing
- No audio permission: the app captures no audio.
- No event-tap probe on a timer (shows in the macOS menu bar indicator).

## Verify
- Unit tests, sender and receiver build, then a manual grant on macOS 27.4.
- Pre-27.3 behaviour: unit tests only.

## Round 2: live status and re-request (measured on macOS 27.4)

Measured with throwaway apps and the system log:
- Screen Recording still shows a dialog (`phase=shown`). Opening Settings in the same click got in its way.
- Accessibility and PostEvent prompts are refused (`phase=notEntitled`): manual only.
- `tccutil reset <service> <own id>` works without admin; the next ScreenCaptureKit call asks again.

Change:
1. Screen Recording keeps "Grant…" (app activated first); no Settings in the same click.
2. Live status: a throwaway event tap for control. Screen: preflight stayed stale after a grant while a
   fresh copy of the app read true (measured), so ask a fresh copy and offer "Relaunch".
3. "Reset Entry" clears a stale entry and asks again.
4. Shorter help text.

MacPaw PermissionsKit has no Screen Recording or Accessibility support, so it is not a
dependency. Only its idea (try the protected resource) is used; no code is copied.

# Fresh start for testing

Permissions and settings outlive a rebuild, on purpose, so a first launch can't be tested.

- `./clean-up.sh one` and `./clean-up.sh`: quit the Debug app, `tccutil reset All <id>`,
  `defaults delete <id>`. Separate from `run.sh`: it neither builds nor starts. Both halves are needed: with the settings kept, the app
  says "lost" instead of "missing".
- Measured on 27.4: `tccutil` refuses `LocalNetwork`, so that prompt may not come back.
- `tccutil` also refuses an app that isn't built, so the script registers a stand-in for a moment.
- Not doing: a reset button in the app.

# Keep the display for 12 s after an iPhone or iPad app quits

Removing a virtual display can hang WindowServer until macOS kills it and logs the user out (macOS 27.4,
3 of 44 removals in the logs). The deadlock is inside WindowServer, so the app can only remove displays less often.

- An iPhone or iPad app that quits keeps its session and display for 12 s. `closing`, refused dials and a
  withdrawn Bonjour service no longer end it sooner. Macs, Android and Windows are unchanged.
- When its service is back, redial at once: a dial begun while it was away never notices.
- After 12 s, shut down in order: stop the capture, wait for it (1 s at most), then remove the display.
- Not doing: `sleeping`. A lock still removes the display at once, and can still hit the hang.
- Verify: unit tests for the rule. Live: quit and relaunch within 12 s keeps the display id in the log.

# Permissions at the moment they are needed (slice K1)

The manual changed: macOS asks when an action needs the permission, and page 3 is there to check and repair.
Details: `docs/ui/slices/K1-permission-moments.md` (not in git).

Measured on 27.4 with a throwaway app:
- Screen Recording: macOS asks once per app. After Deny every request is silent, also after a restart. So "asked" must be saved,
  and the app opens System Settings itself.
- Quit & Reopen quits normally and starts the app with no arguments. One run; reopening with the permission on is not measured.
- Accessibility: no dialog. After a request the app is under + > Recently Requested. `tccutil reset Accessibility` takes the
  permission away; whether the row leaves the list was not checked.
- Local Network: the browser says `ready` before the person has answered, so `ready` is no proof.

- `TCCAccessPreflight` (private) in a new process tells Screen Recording never asked, off and on apart. Not useful for Accessibility.
- Same bundle ID, other signature: the list keeps showing the old entry as on, the app reads "never asked" even after macOS
  asked, and only a reset helps.

Change (approved 2026-12-25):
1. A press on a device asks for Screen Recording the first time, then opens System Settings. Nothing starts by itself while it is off.
2. Save the pressed device; after reopening show page 1 and connect it.
3. First touch, or control turned on, asks for Accessibility once. From 27.3 page 3 opens.
4. Page 3: new order, three drawings, "open settings…" and "reopen".
5. Rows say only what is known. Reset is offered only when macOS does not recognise the app, or after a failed try
   for Accessibility.

Not doing: other changes in this version of the manual, and `MacSender`'s own permission wait, which the old sender uses.

# WindowServer's death and displays that are gone

- `terminationHandler` takes no arguments: macOS 27.4 passes one, Swift retained a second that was garbage.
- A display that is gone reads as (0,0) with no size. `VirtualDisplay.position(in:)` turns that into nil, so it
  is never enforced or saved as the person's placement.
- The freeze itself is inside macOS 27.4 (same stack: lwouis/alt-tab-macos#6219). Not fixed here.
- Every end of a session (lock, Disconnect, app quit) lets the capture stop before the display goes, at most 1 s:
  `MacSender.keep(_:until:atMost:)`. Good order, not proven to prevent the freeze.
- `DisplayArrangement.nearestFit` works out where macOS would put a display, so a place that is taken costs one
  display change at most, and none when the display is there already.
- Not covered: OpenDisplay itself quitting or crashing. macOS then removes its displays at once.
