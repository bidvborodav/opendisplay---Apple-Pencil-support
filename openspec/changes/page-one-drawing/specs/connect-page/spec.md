# Spec Delta

## Purpose

Page 1 of OpenDisplay One: one drawing in which the devices are the buttons, on the mac that sends and on the mac that is a screen.

## ADDED Requirements

### Requirement: A press does the main job of a device
On the transmitter a press on a ready device SHALL connect it. A press on a device in any other state, or on this mac, SHALL open its options. A press MUST NOT disconnect a device, and MUST NOT retry a failed one.

#### Scenario: A ready device
- **WHEN** the person presses a ready device while options are open
- **THEN** the options fold away and the device connects

#### Scenario: A failed device
- **WHEN** the person presses a failed device
- **THEN** its options open with the reason, *dismiss* and *try again*, and nothing connects

#### Scenario: A permission is missing
- **WHEN** screen recording is off and the person presses a ready device
- **THEN** macOS is asked, and once it is allowed but needs a reopen, the next press reopens the app

#### Scenario: A double press
- **WHEN** a second press follows within 400 ms
- **THEN** it does nothing

### Requirement: Options show one thing at a time
The options SHALL unfold from the tabs over the drawing. They fold with *hide*, Escape, a second press on the same device, or a press on the empty map.

#### Scenario: Another device
- **WHEN** the person presses another connected device while options are open
- **THEN** the options stay up and show the other device

#### Scenario: A question is open
- **WHEN** a warning is open and the person presses Escape twice
- **THEN** the first press closes the warning and the second one folds the options

#### Scenario: The device is no longer connected
- **WHEN** the device whose options are open becomes ready or leaves
- **THEN** the options fold away

### Requirement: The strip speaks only when the person has something to do
The strip SHALL show one sentence about one device, in this order: needs permission, failed, check device, not answering, controlled. Without a device near it says how to begin. Otherwise there is no strip.

#### Scenario: Two devices need the person
- **WHEN** one device failed and another is not answering
- **THEN** the strip speaks about the failed one, and after *dismiss* about the other

#### Scenario: The app works by itself
- **WHEN** a device is starting, reconnecting or recovering
- **THEN** there is no strip, and the options of that device say what happens

### Requirement: The drawing says what is connected
A cable SHALL be drawn as one line with a plug at each visible end, and wifi as waves. A device that is ready, failed, asleep or needs permission has neither. A number on the drawing SHALL always have a row with the same number, and the other way round.

#### Scenario: Without a picture
- **WHEN** the options of this mac are open and no device is connected
- **THEN** neither the drawing nor a row has a number

#### Scenario: More than five devices
- **WHEN** seven devices are near and the seventh connects
- **THEN** it stands on the first page of the map, and the map shows that page

### Requirement: The receiver has the same page
On the receiver, this mac SHALL open its options, or show the window while it is closed. The other mac opens its options only while it sends a picture. *Control this mac* stands there, and turning it off while it is in use asks first.

#### Scenario: The window is closed
- **WHEN** a picture arrives, its window is closed and the person presses this mac
- **THEN** the window shows, and no options open

#### Scenario: On wifi
- **WHEN** the two macs are connected over wifi
- **THEN** the switch is off and dimmed, and the right and the wrong cable are shown
