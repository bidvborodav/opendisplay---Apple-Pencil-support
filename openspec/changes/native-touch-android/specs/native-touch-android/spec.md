# native-touch-android

## ADDED Requirements

### Requirement: Android sends every finger to a sender that asks

The Android app SHALL announce `touches` in `hello`, and SHALL send `touches` (PROTOCOL.md 6.9) only while the sender has it turned on with `touchConfig`.

#### Scenario: The sender asks

- **WHEN** the sender sends `touchConfig` with `enable` true and a new gesture starts
- **THEN** every change of the fingers goes out as `touches`, and no `touch` or `scroll` for that gesture

#### Scenario: An older sender

- **WHEN** the sender never sends `touchConfig`
- **THEN** fingers go out as `touch` and `scroll`, as before

#### Scenario: The app leaves the foreground

- **WHEN** fingers are down and the app is paused or the picture ends
- **THEN** the app sends an empty list, and those fingers do nothing until they have left the glass
