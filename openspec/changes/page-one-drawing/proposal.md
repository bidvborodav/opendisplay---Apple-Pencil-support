# Proposal

## Why

The designer's manual moved to v1.1 (version `1798825799-c455`, canvas `1798825802-4dfe`, pages "v1.1" and "Handover"). Page 1 is now one drawing that fills the window: the devices are the buttons, and their options unfold from the tabs. Settings no longer need pages of their own, so a person changes something and sees the result in the same place.

## What Changes

- **Page 1, transmitter.** The map fills the page. *This mac* becomes a button too. A press connects a ready device; every other press opens options. A failed device no longer retries on a press.
- **Options** rise from the tabs while the map glides up. This mac: mode, quality, displays. A device: disconnect, display size, touch controls, or the way out of a failure.
- **Strip.** One sentence over the tabs, only while the person has something to do. The help line goes.
- **Drawing.** New cable routes with plugs, wifi as waves, one frame for every selection, bases on the pixel grid, five devices on a page of the map.
- **Pages.** The transmitter has 3 (connect, permissions, app) instead of 4, the receiver 2 (receive, app) instead of 3. The pages *picture* and *control* move into the options.
- **Receiver page 1** has the same build: both macs can be pressed, and *control this mac* stands in the options of the other mac.
- **Words** follow the manual: "other devices", "not answering", "control this mac", questions as titles of warnings.

Out of scope: `Mac/`, `MacReceiver/`, `Shared/`, the protocol, sounds, iOS, Android, Linux and Windows.

## Left for later, in the manual but not here

- Keep the choice after *dismiss* on a direct cable when the app quits (`cableOptOut`): an engine change.
- `FirstTouch` on the device: slice T.
- A Device menu and context menus: `docs/ui/PLAN.md` leaves menu bar menus out.

## Overlap

No open pull request touches `One/`, which is not in upstream yet. #638 (device count) and #632 (receiver screen) change the two older apps.

## Capabilities

### New Capabilities

- `connect-page`: what page 1 of OpenDisplay One shows and what a press does, on both sheets.

### Modified Capabilities

None.

## Impact

- `One/UI`, `One/Model`, their unit and UI tests, the catalogue's list of samples, `project.yml` (new pure files in the unit test target).
- Platforms: macOS only, and only OpenDisplay One. Peers see nothing new.
