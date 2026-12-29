# Tasks

- [ ] 1.1 (touch screen, ask first) Find a way to show the Dock on the device's display without moving the pointer; verify it five times on iPad and iPhone, or drop the button
  First half, 29 December, iPhone's display on macOS 27.4, scripted fingers from a second helper, Dock always shown on the Mac's screen:
  no Dock on the device after one-finger swipes up from the lower edge (quick, slow, long, with a hold), a push down against it,
  a press on it, or two fingers up. Each once or twice. In the same runs a tap reached a test window as direct touch, and three fingers up
  opened Mission Control, so the fingers did arrive. The pointer never moved.
  The Dock has code for this in a private Sidecar connection, which we don't use. By the person's report, pushing the mouse against the lower edge of the iPhone's display brings the Dock there. Not measured: a hidden Dock, the iPad, whether the
  Dock answers to touch there, and an app borrowing the pointer for that push.
- [x] 2.1 Messages in `PROTOCOL.md`, and the Mac posts text and named keys; unit tests for several languages, emoji, a malformed message and a lost connection
- [x] 2.2 The Keyboard button and the text view on iPad and iPhone (the Dock waits for 1.1), with spoken names and 44 point targets; verify that both apps build and all unit tests pass
- [ ] 3.1 (touch screen, ask first) By hand on iPad and iPhone: type in two languages, delete, Return, open and hide the keyboard, rotate with it open, and use the Mac's mouse meanwhile
  Begun 29 December on an iPhone 16 Pro, by the person's report: letters arrive, also Ukrainian; emoji and delete work. In landscape the
  picture was zoomed and blurred for two seconds as it moved up; fixed, and checked on the phone in landscape: moved by 224 points twice,
  size unchanged. Open: the iPad, Return, rotating with the keyboard open, dictation, swipe typing, languages that compose characters.
