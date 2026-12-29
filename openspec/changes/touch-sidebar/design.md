# Design

**1. The device's keyboard, not a drawn one.** It has every language, dictation and accessibility for free. Text goes as text; Return, Delete, Tab, Escape and the arrows go as named keys.

The field on the device may correct itself (dictation, swipe typing, composed characters). Only the difference goes out, as deletions and new text. A touch on the picture starts afresh, so that no correction reaches back to another place. In scripts where the Mac deletes less than a whole character at once, a correction may leave a part behind.

The sender offers typing in `touchConfig`. It stays offered while real touch pauses, as in a rotation, so that the keyboard stays open.

**2. The Mac has one keyboard focus.** Text goes to the window in front, whichever display it is on. Someone typing on the Mac at the same moment types into the same window. Touching a window on the device brings it to the front first.

**3. The keyboard covers part of the picture.** The picture moves up, so that the place touched last stays in view.

**4. The Dock is an open question.** macOS shows it on one display at a time and moves it when the pointer is pushed against the lower edge of another. A swipe from the lower edge did not bring it on the iPad. To measure: such a swipe with the home indicator deferred, and the public ways to show the Dock, each without moving the pointer.
