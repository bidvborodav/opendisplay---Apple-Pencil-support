# Design

## Source

`docs/ui/design/` (local copy): `5-build.md` has the numbers, `components/src/*.jsx` the behaviour. Where the canvas and the manual differ, the manual is newer and wins.

## Parts

| Part | Job |
|---|---|
| `ConnectRules` | pure: what a press does, who the strip speaks about, which five are on a page |
| `MapDrawing` | pure: places, cables, plugs, waves, numbers |
| `ODDeck` | the drawing, the keys, the strip and the options over each other, and how they move |
| `ODStrip`, `ODOptions` | the two things that stand on the tabs |
| `MapSpot` | a device or this mac as a button: frame, chevron, focus ring. Used by both sheets |
| `DeviceMap`, `ReceiverMap` | the drawing of each sheet |

Pages still take values and closures only.

## Decisions

- **Motion.** One spring on one value moves the options and the map together. SwiftUI transitions keep the content of what folds away, and can turn back halfway.
- **A number has one source.** `MapDrawing.numbers` answers for the drawing and for the rows.
- **Lines are not scaled.** `ODDrawing` takes the width of a line on the screen and divides it by its own scale.

## Different from the manual, on purpose

| Manual | Here | Why |
|---|---|---|
| state codes in hover tips | none | decided on 2026-12-23: no developer tags in the UI |
| "Studio Mac" on the receiver | "the other mac" | a sender does not say its name |
| 10 seconds to reconnect | 20 for Android on usb | that is what the engine does |
| connected devices come first | every device that is not just ready | one that failed or reconnects must not hide behind "more" either |
| top strip 44 pt in the window | 52 pt | still open with the designer |
| five answers for a permission | also "macOS lists an old copy", with its own sentence | the app can tell, and *open settings* would mislead |
| the background choice has no note | keeps "open OpenDisplay again to see this sheet." | it is the only hint at the way back |
| the map keeps its height with a device below | it stands 44 pt higher then, and higher still while that device has its options open | otherwise the strip covers the state of that device, and its own options cover the device |
