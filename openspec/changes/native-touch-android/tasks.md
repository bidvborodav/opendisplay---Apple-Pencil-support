# Tasks

- [x] 1.1 `FingerTracker`, the messages and the hook in the app, with unit tests: ids, last lift, a mode change with a finger down, pen, leaving the foreground; verify that all Android unit tests pass and the app builds
  The code and tests are written. Protocol and network code compile and the 38 protocol tests pass (Kotlin 2.1.21, no Android SDK).
  With the SDK and Java 17: all 98 unit tests and lint pass, and the debug app builds.
- [ ] 1.2 On an Android device with a sender without `touchConfig`: tap, drag and scroll are unchanged
- [ ] 1.3 (touch screen, ask first) With `-nativeTouch YES`: tap, drag, scroll, pinch, three fingers, the top edge in full screen, a rotation, and unplug and lock with a finger down
