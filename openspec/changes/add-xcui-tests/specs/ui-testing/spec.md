# Spec Delta

## Purpose

Lets a developer check what the OpenDisplay apps show on screen by running UI tests on their own machine.

## ADDED Requirements

### Requirement: One-command local run
The project SHALL run the UI tests of one app, or of all three, with a single command that needs no manual project generation.

#### Scenario: Run one app
- **WHEN** the developer runs the command for the iOS app
- **THEN** the project is generated, the app is built, its UI tests run on a simulator, and the command exits non-zero if any test fails

#### Scenario: Run everything
- **WHEN** the developer runs the command without naming an app
- **THEN** the UI tests of all three apps run

### Requirement: Tests do not disturb the developer's setup
UI test runs MUST NOT connect to devices, check for updates, replace the existing Debug build, end a running Debug app, or change its settings or permission grants.

#### Scenario: Debug app already running
- **WHEN** a Mac UI test run happens while the Debug app is running
- **THEN** the Debug app keeps running, and its settings and permission grants are unchanged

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

### Requirement: Unchanged CI
Existing CI test and build commands MUST NOT start running UI tests.

#### Scenario: Existing Mac test job
- **WHEN** CI tests the `OpenSidecarMac` scheme
- **THEN** only the unit tests run
