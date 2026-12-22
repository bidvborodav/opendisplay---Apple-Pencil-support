# Spec Delta

## Purpose

Lets a developer check what the OpenDisplay apps show on screen by running UI tests on their own machine.

## ADDED Requirements

### Requirement: One-command local run
The project SHALL run the UI tests of one platform (iOS Simulator or macOS desktop), or of both, with a single command that needs no manual project generation.

#### Scenario: iOS Simulator
- **WHEN** the developer runs the iOS command
- **THEN** the project is generated, the app is built, its UI tests run on a simulator, and the command exits non-zero if any test fails

#### Scenario: macOS desktop
- **WHEN** the developer runs the macOS command
- **THEN** the UI tests of the sender and of the Mac receiver run

#### Scenario: Run everything
- **WHEN** the developer runs the command without naming a platform
- **THEN** the UI tests of both platforms run

### Requirement: Tests do not disturb the developer's setup
UI test runs MUST NOT connect to devices, check for updates, replace the existing Debug build, end a running Debug app, or change its settings or permission grants.

#### Scenario: Developer's sender already running
- **WHEN** a command that starts the test receiver is run while `OpenDisplay` or `OpenDisplay Dev` is running
- **THEN** it stops with a message asking to quit that app, and leaves it running with its settings and permission grants unchanged

#### Scenario: Sender under test
- **WHEN** the sender is launched by a UI test with a device plugged in
- **THEN** it does not connect to that device

### Requirement: Smoke coverage of each app
Each app SHALL have a UI test that launches it and verifies its main screen.

#### Scenario: Mac apps
- **WHEN** the sender or the Mac receiver is launched
- **THEN** its control window shows the title, main controls and Quit button

#### Scenario: iOS app
- **WHEN** the iOS app is launched and Settings & Help is opened and closed
- **THEN** the idle screen, the settings sheet and the idle screen again are shown

### Requirement: End-to-end run of both apps
The suite SHALL connect the Mac sender to the Mac receiver on the same desktop and verify on both sides that a stream is up.

#### Scenario: Connect and stream
- **WHEN** the developer runs the end-to-end command, with Screen Recording granted to the test sender
- **THEN** the sender reports one connected device, the receiver reports the connection and receives frames in a windowed video window, and disconnecting returns both to idle

#### Scenario: Permission missing
- **WHEN** the end-to-end run starts without that permission
- **THEN** it fails with a message naming the app to grant it to and the command that grants it

### Requirement: End-to-end run over the cable
On request, the suite SHALL connect the Mac sender to the named receiver on a second, cabled Mac.

#### Scenario: Stream over the cable
- **WHEN** the developer runs the cable command with the receiver app open on the second Mac
- **THEN** the sender reports a stream over the cable and the receiver reports shown frames

### Requirement: Permission flow through the system UI
On request, the suite SHALL grant Screen Recording to the test sender through the system prompt and System Settings, changing no other app's permissions.

#### Scenario: Grant
- **WHEN** the developer runs the permission command
- **THEN** the test asks from the app, follows the prompt to System Settings, switches on the test app only, and the relaunched app shows it as granted

#### Scenario: Debug app's grants
- **WHEN** the permission command runs
- **THEN** it reports, without changing anything, whether the Debug app is still allowed to record the screen and listed for app control, and records what the app itself shows if it was not already running

### Requirement: Touch ID confirmation
The permission test SHALL recognise the macOS authentication sheet, and MUST leave the fingerprint or password to the person at the keyboard: it never types or stores a credential and does not try to bypass the sheet.

#### Scenario: Cancelled
- **WHEN** the test cancels the sheet
- **THEN** the switch stays off

#### Scenario: Approved
- **WHEN** a person confirms with Touch ID or password
- **THEN** the switch is on and the relaunched app shows the permission as granted

#### Scenario: Nobody answers
- **WHEN** the sheet is still open after two minutes
- **THEN** the test fails saying that nobody answered it

### Requirement: Unchanged CI
Existing CI test and build commands MUST NOT start running UI tests.

#### Scenario: Existing Mac test job
- **WHEN** CI tests the `OpenSidecarMac` scheme
- **THEN** only the unit tests run
