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
