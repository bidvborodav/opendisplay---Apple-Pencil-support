# touch-sidebar

## ADDED Requirements

### Requirement: Typing on the device

When the Mac offers typing together with real touch, the app on iPad and iPhone SHALL offer a button that opens the device's keyboard, and what is typed SHALL reach the window in front on the Mac.

#### Scenario: Typing

- **WHEN** the person touches a text field on the device's display, opens the keyboard and types
- **THEN** the same text appears in that field, in any language, and the Mac's pointer does not move

#### Scenario: The connection is lost

- **WHEN** the connection is lost with the keyboard open
- **THEN** no key stays down on the Mac

### Requirement: The Dock

While real touch is on, the app SHALL offer a button that shows the Mac's Dock on the device's display, without moving the Mac's pointer.

#### Scenario: Showing the Dock

- **WHEN** the person touches the Dock button
- **THEN** the Dock appears on the device's display and its icons can be touched
