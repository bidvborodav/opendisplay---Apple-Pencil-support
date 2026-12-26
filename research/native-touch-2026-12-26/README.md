# Native touch on macOS 27: result of the spike

26 December 2026, MacBook Pro (M1 Pro), macOS 27.4 (26D5036g), Xcode 27.0. For [#554](https://github.com/peetzweg/opendisplay/issues/554). Tool: [`tools/touch-spike`](../../tools/touch-spike/README.md).

**Native touch works on our hardware, including the touch interface.** macOS 27.4 treats a virtual touch screen on a `CGVirtualDisplay` as real touch, and window buttons grow under a held finger. What stands in the way of a release is Apple's approval of the entitlement, not the technique.

## Checks

| Check | Result | Evidence |
|---|---|---|
| 1. Bound to the display | pass, 4 of 4 | `digitizer attached … displayUUID: 58FF5ED3-… serviceStatus: matched` in `attach.log` and `run-1` to `run-3` |
| 2. Direct touch | pass, 3 of 3 | recognizers get touches of type direct (event type 37), no mouse event |
| 3. A tap presses a button | pass, 3 of 3 | the button's action fires from event type 37; the pointer does not move |
| Pinch with two fingers | pass, 3 of 3 | 30 changes, magnification up to 2.64 (3.64 times the size); the fingers ended 4 times as far apart, and macOS counts from the first change |
| 4. Window buttons grow | pass, 2 of 2 | the close button goes from 14 to 26 points in a window of its own, `NSStopLightControlWindow` |

The control run sends the same taps as mouse clicks. The button fires there too, and checks 2 and 3 fail, as they should (`control.log`).

Run 1 did not measure check 4 fully: the button's own frame stays at 14 points, and only its picture (`run-1-held.png`) showed that the buttons had left the window. Runs 2 and 3 found the window they move to. A test that only reads the frame of the button misses the growth.

| No finger (after the hold) | Finger held | Finger held in TextEdit |
|---|---|---|
| ![](1-released.png) | ![](2-held.png) | ![](3-held-textedit.png) |

The buttons are grey in the first picture because another window was in front. TextEdit opens a second window of the same size (282 × 192) at the same offset, so the growth does not depend on our app. WindowServer kept running through all runs, and no device was left behind.

## Answers for #554

- **Can our sender create the device?** Yes, with `com.apple.developer.hid.virtual.device`. A paid account gets the development variant by itself; it runs only on Macs in the profile. Xcode 27.0 downloads that profile and then refuses to build with it, so the test app is signed with `codesign`.
- **How is it bound to a virtual display?** With the property `displayUUID`, as a string.
- **Is it treated like a built-in screen?** Yes for taps, pinch and enlarged window buttons on 27.4. Vibepollo saw no growth on 27.2.1.
- **Before 27.3?** Not tested here.

## Not tested

- Fingers from a real iPad, iPhone or Android device, and the delay they would add. All fingers were scripted.
- A display that OpenDisplay streams. The test made its own.
- Scrolling, the Dock, Mission Control, menus, more than two fingers, rotation, several displays.
- Any macOS other than 27.4.
- A build for other people's Macs.

## Recommendation

Build it, behind the mouse simulation as the fallback.

1. **Ask Apple for the distribution entitlement now.** Without it only developers can use the feature, and the wait is unknown.
2. **Meanwhile, propose the feature as its own change:** `TouchSink`, a `contacts` message with every finger, and a helper app that alone carries the entitlement.
3. **Start with a trial on a real stream:** real fingers on an iPad, with the delay measured against today's path.

The user also has to add the app under System & App Protection Override with "Override System Protections". OpenDisplay already needs that entry for its mouse simulation, but a separate helper may need its own. That is open.
