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
- **The drawing moves as one.** `ODDeck` puts it in a geometry group. Without it, each part moves at its own time.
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
| the map keeps its height with a device below | it stands 44 pt higher then, and higher still while any options are open (`MapLift`) | otherwise the strip covers the state of that device, and open options cover the device. With a third row above this mac there is no room: then only its own options bring it into sight |
| this mac has one height | 16 pt higher while it shows "needs permission" among several devices | the state stands under the name and needs the room |
| the map lifts by the same step for every part | further for this mac with a missing permission among several | its options are the highest, and would cover it. The cost: the top strip cuts off the device above this mac while they are open |
| the question before a switch pushes the page down, and is titled "read this first" | on page 1 it lies over the drawing. Its title asks: "switch to receiver?" | pushed down, the map ran into the keys at its foot. The manual itself asks for a question in the title |
| *other devices* and *more* stay under the options | they fade while the options are open | nothing that is covered can take the focus |
| a second press within 400 ms on a device does nothing | the same on the empty ground | the map moves away under the pointer, so the second half of a double click lands beside the device |

## Known

XCUITest calls the *controls* row of a touch device not hittable, while a real click opens it. The cause was not found; its helper view, its line, its clip and its empty middle are ruled out. Apple's accessibility audit passes there.
