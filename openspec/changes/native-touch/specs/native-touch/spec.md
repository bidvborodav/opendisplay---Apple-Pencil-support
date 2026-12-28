# native-touch Specification

## ADDED Requirements

### Requirement: Fingers arrive as real touch
While native touch is on for a session, the sender SHALL deliver every finger from the receiver to macOS as direct touch on that session's display, up to 10 fingers, and SHALL NOT move the pointer for them.

#### Scenario: A tap
- **WHEN** the person taps a button on the receiver
- **THEN** the button's action runs, and the pointer stays where it was

#### Scenario: A pinch
- **WHEN** the person pinches with two fingers over content that can zoom
- **THEN** the content zooms

#### Scenario: More than ten fingers
- **WHEN** an eleventh finger lands
- **THEN** it is ignored, and the first ten keep working

### Requirement: Only a receiver that asks gets a touch screen
A receiver that can send every finger SHALL say so with `touches` true in `hello`. The sender SHALL NOT create a touch screen for any other receiver.

#### Scenario: A receiver without the feature
- **WHEN** a Mac, an Android device or an older iPad app connects
- **THEN** no touch screen is created, and no `touchConfig` is sent

### Requirement: The sender says when to send fingers
The sender SHALL send `touchConfig` with `enable` true only after macOS has accepted the touch screen for the display, and with `enable` false as soon as it can no longer deliver real touch. A receiver SHALL treat native touch as off at the start of every connection.

#### Scenario: The touch screen is ready
- **WHEN** the session's display has a working touch screen
- **THEN** the receiver gets `touchConfig` with `enable` true

#### Scenario: The connection is replaced
- **WHEN** the receiver connects again while the touch screen still works
- **THEN** the sender sends `touchConfig` with `enable` true again

#### Scenario: The touch screen fails during a session
- **WHEN** the touch screen stops working
- **THEN** the receiver gets `enable` false, and the next touch works through the mouse simulation

### Requirement: The receiver sends every finger at once
While native touch is on, the receiver SHALL send `touches` whenever a finger lands, moves or lifts, with every finger that is down. Each finger has an `id` that stays the same until it lifts. The receiver SHALL NOT delay the first contact, send predicted positions, or send `touch` or `scroll` for the same fingers.

#### Scenario: A second finger lands
- **WHEN** one finger is down and a second lands
- **THEN** the next `touches` lists both, and the first keeps its `id`

#### Scenario: The last finger lifts
- **WHEN** the last finger lifts
- **THEN** the receiver sends `touches` with no contacts

#### Scenario: The mode changes while a finger is down
- **WHEN** `touchConfig` arrives while a finger is down
- **THEN** that finger never acts in the new mode, which applies once all fingers have lifted

### Requirement: No finger stays behind
The sender SHALL lift every finger when the connection is lost or replaced, when the session ends, and before the display changes or goes away. A receiver SHALL lift every finger when its app leaves the foreground.

#### Scenario: The cable is pulled during a drag
- **WHEN** the connection is lost while a finger is down
- **THEN** macOS sees the finger lift

#### Scenario: OpenDisplay crashes
- **WHEN** the sender ends without warning
- **THEN** the virtual touch screen disappears with it

### Requirement: The mouse simulation stays the fallback
When native touch is not on, both sides SHALL behave as they did before this change.

#### Scenario: An older receiver
- **WHEN** a receiver without this feature connects
- **THEN** its `touch` and `scroll` work as before

#### Scenario: An older sender
- **WHEN** the sender never sends `touchConfig`
- **THEN** the receiver sends `touch` and `scroll` as before

#### Scenario: The Mac cannot do it
- **WHEN** the macOS version, the permission or the helper is missing
- **THEN** no touch screen is created, the reason is in the log, and the session starts as before

#### Scenario: The helper dies or hangs during a touch
- **WHEN** the helper ends or stops answering while a finger is down
- **THEN** OpenDisplay and the stream keep running, and the next touch works through the mouse simulation

### Requirement: Apple Pencil and trackpads are unchanged
Native touch SHALL apply only to fingers on the glass.

#### Scenario: The pen lands while a hand rests on the glass
- **WHEN** Apple Pencil touches the glass while fingers are down
- **THEN** the fingers lift on the Mac, and each of them does nothing until it has left the glass

#### Scenario: A trackpad on the iPad
- **WHEN** the person clicks with a trackpad connected to the iPad
- **THEN** the click arrives as before
