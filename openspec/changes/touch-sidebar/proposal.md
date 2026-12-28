# Proposal

## Why

With real touch, an iPad or iPhone can be used without the Mac's mouse, but two things are out of reach: the Dock and a keyboard. The person who tried it named this the main problem. Apple's Sidecar has [a sidebar with buttons for both](https://support.apple.com/en-us/102597).

## What Changes

- Two buttons at the side of the picture on iPad and iPhone: **Dock** and **Keyboard**. They show only while real touch is on, and can be hidden.
- **Keyboard** opens the device's own keyboard, with its languages and dictation. What is typed goes to the Mac.
- **Dock** shows the Mac's Dock on this device's display. The first task finds out how; if no way is reliable, the button is dropped and the result written down.
- Neither button moves the Mac's pointer: two devices and the Mac's own mouse were used side by side, and that must stay.

Out of scope: modifier keys, undo, a menu bar button (a swipe from the top works), hardware keyboards, Android. Android can use the same messages later.

## Overlap

- [#247](https://github.com/peetzweg/opendisplay/pull/247) and [#251](https://github.com/peetzweg/opendisplay/pull/251): a sidebar with modifier keys and an on-screen keyboard, open, in conflict with `main`. They send key codes (`key`). This change sends text, which any language needs.
- [#316](https://github.com/peetzweg/opendisplay/pull/316), a draft: hardware keyboards over USB.
- Issues [#7](https://github.com/peetzweg/opendisplay/issues/7), [#153](https://github.com/peetzweg/opendisplay/issues/153).

## Capabilities

### New Capabilities

- `touch-sidebar`: the Dock and a keyboard for a device used by touch alone.

### Modified Capabilities

None.

## Impact

- `iOS/`: the buttons and a view that takes text. `Mac/`: post the text, show the Dock. `PROTOCOL.md`: additive messages, offered by the sender, so other peers see nothing new.
- Typing needs the Accessibility permission, which OpenDisplay already asks for.
