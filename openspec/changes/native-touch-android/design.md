# Design

**1. The same rules as on the iPad.** A gesture lasts from the first finger to the last lift and goes out one way only. Ids are our own: Android reuses a pointer id as soon as a finger lifts.

**2. Android's touches arrive in batches.** While real touch is on, the app asks for them unbuffered, so that a finger is not held back until the next frame. Only the newest position is sent, as on the iPad.

**3. A new first finger ends whatever came before.** While no picture is shown the app drops touch events, so it can miss a lift. `ACTION_DOWN` always means that nothing else is down.

**4. Edges stay as they are.** The app already hides the system bars so that the first swipe only shows them. Whether that is enough for the Mac's edge gestures is part of the trial.
