# Tasks

- [ ] 1.1 (kept open by the person, 29 December) (touch screen, ask first) Find a way to show the Dock on the device's display without moving the pointer; verify it five times on iPad and iPhone, or drop the button
  First half, 29 December, iPhone's display on macOS 27.4, scripted fingers from a second helper, Dock always shown on the Mac's screen:
  no Dock on the device after one-finger swipes up from the lower edge (quick, slow, long, with a hold), a push down against it,
  a press on it, or two fingers up. Each once or twice. In the same runs a tap reached a test window as direct touch, and three fingers up
  opened Mission Control, so the fingers did arrive. The pointer never moved.
  The Dock has code for this in a private Sidecar connection, which we don't use. By the person's report, pushing the mouse against the lower edge of the iPhone's display brings the Dock there. Not measured: a hidden Dock, the iPad, whether the
  Dock answers to touch there, and an app borrowing the pointer for that push.
- [x] 2.1 Messages in `PROTOCOL.md`, and the Mac posts text and named keys; unit tests for several languages, emoji, a malformed message and a lost connection
- [x] 2.2 The Keyboard button and the text view on iPad and iPhone (the Dock waits for 1.1), with spoken names and 44 point targets; verify that both apps build and all unit tests pass
- [x] 2.3 Polish, asked for after the first try: the button can be dragged to either side, stays there and tucks into a slim tab at the edge after 3 seconds; the extra keys have a solid bar
  and the arrows repeat while held; verify on the phone's own screen
  Seen on the iPhone in portrait: bar, keys and button. Also seen there: dragging, the tab, and its place kept over an update.
  Not yet seen: the tab on the right side, its place beside the camera in landscape, dark mode, the iPad.
  Known: the picture moves up for the place touched last, which can be the wrong one. Better: the Mac says where the text field is.
- [ ] 2.4 UI tests on an iPhone simulator, asked for on 29 December. The test plays the Mac: it connects to the app, sends one picture and
  reads what was typed, so the app needs no test code beyond a debug option that keeps it off the network (`-advertise NO`; a running
  OpenDisplay could connect to the simulator otherwise). Verify: typing, delete, Return, extra keys, repeat while held, hiding; dragging to both sides,
  the tab, the place kept over a restart; no button without the Mac's offer or with the setting off; landscape. The tests must fail when a behaviour is broken on purpose
  Written on 29 December, not run yet: the Xcode 27.0 beta can't start UI tests on macOS 27.4 (the system refuses its DTServiceHub). It needs a newer Xcode.
  Checked without Xcode's runner, on an iPhone 17 simulator with iOS 26.5: the app takes the test's picture, shows the button and the tab when offered typing,
  shows no button otherwise, and is not on the network. Start the simulator first and let it settle: a start together with the tests overloaded the Mac.
  To look at in the first run: the button's accessibility modifiers come after `.position`, so its spoken frame may be the whole screen
- [ ] 3.1 (touch screen, ask first) By hand on iPad and iPhone: type in two languages, delete, Return, open and hide the keyboard, rotate with it open, and use the Mac's mouse meanwhile
  Begun 29 December on an iPhone 16 Pro, by the person's report: letters arrive, also Ukrainian; emoji and delete work. In landscape the
  picture was zoomed and blurred for two seconds as it moved up; fixed, and checked on the phone in landscape: moved by 224 points twice,
  size unchanged. Open: the iPad, Return, rotating with the keyboard open, dictation, swipe typing, languages that compose characters.
