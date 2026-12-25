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
