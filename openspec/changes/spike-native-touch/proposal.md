# Proposal

## Why

Fingers on an iPad, iPhone or Android device reach the Mac as a simulated mouse, so macOS never shows its touch behaviour. macOS 27 accepts a virtual HID touch screen as real touch when it names its display, and the paid developer account can now sign one for development. Nothing of this has run on our hardware yet ([#554](https://github.com/peetzweg/opendisplay/issues/554), an open spike).

## What Changes

- New `tools/touch-spike/`: a small signed test app. It makes a virtual display and a virtual touch screen bound to it, sends scripted fingers, and records what macOS does with them.
- New `research/native-touch-2026-12-26/README.md`: the result of four checks, and a recommendation to build native touch or not.

| Check | Pass |
|---|---|
| 1. Bound | macOS logs "digitizer attached" with the UUID of the virtual display |
| 2. Direct touch | A gesture recognizer receives a touch of type direct, not a mouse event |
| 3. Press | A tap presses a button, and the pointer does not move |
| 4. Touch interface | Window buttons grow under a held finger |

Checks 1 to 3 prove native touch. Check 4 proves the touch interface; it can fail without failing the spike.

Out of scope: `TouchSink`, the `contacts` message, a helper app for the entitlement, Apple Pencil, the Dock, distribution, and macOS before 27.

## Capabilities

### New Capabilities

None. This is research; no app behaves differently (`skip_specs: true`).

### Modified Capabilities

None.

## Impact

- No change to `Mac/`, `One/`, `Shared/`, `iOS/`, `PROTOCOL.md` or the root `project.yml`.
- The developer account gets one new App ID with the capability "HID Virtual Device (development)", one macOS development profile, and this Mac in its device list.
- This Mac gets one new entry in System Settings > Privacy & Security > System & App Protection Override. It can be removed after the spike.
- Bad data from a virtual touch screen can crash WindowServer, which ends the login session and closes every app.
