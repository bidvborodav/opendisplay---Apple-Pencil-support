# Design

## Context

`project.yml` (XcodeGen) is the source of the Xcode project; `generate.sh` builds it. The sender is a menu bar app by default. `AGENTS.md` requires stable Debug bundle IDs and signing, because macOS ties permission grants to them.

## Goals / Non-Goals

**Goals:** smoke tests, a structure that makes the next test cheap, a safe one-command run.

**Non-Goals:** CI integration, Android/Linux/Windows, streaming or Apple Pencil end-to-end tests, permission-dialog automation.

## Decisions

- **Layout:** `UITests/Support/Screen.swift` (base: app handle, wait helpers), then `UITests/{Mac,Receiver,iOS}/` with `*Screen.swift` page objects and `*UITests.swift`.
- **Own identity for Mac test builds.** A debug-type `UITest` configuration, used only by the `UITests-*` schemes, gives sender and receiver their own bundle ID, product name and display name (`….mac.uitest`, `….mac.receiver.uitest`), set per target in `project.yml`. macOS ties permission grants and preferences to the bundle ID, so sharing the Debug ID could knock out the grants of `OpenDisplay Dev`.
- **Separate schemes** (`UITests-Mac`, `UITests-Receiver`, `UITests-iOS`). Adding UI tests to `OpenSidecarMac` would make CI run them.
- **Launch arguments instead of test hooks.** `UserDefaults` reads them without any app change: sender `-presentation dock -autostart NO -SUEnableAutomaticChecks NO`; receiver `-SUEnableAutomaticChecks NO`; iOS `-onboardingDismissed YES`. Dock mode gives a normal window, avoiding menu bar automation.
- **Query by visible text**, only inside page objects. Alternative: accessibility identifiers, which would touch app files; add them when text proves unstable.
- **Read-only smoke tests.** They change no setting, so each run starts the same.
- **Separate build folder** `~/Library/Developer/Xcode/DerivedData/OpenDisplay-UITests`, so the app `run.sh` launches is never rebuilt. It must be outside `~/Documents`: test bundles built there have failed to load.
- **One script**, `tools/uitest.sh [mac|receiver|ios|all]`, wrapped by pnpm scripts. iOS uses an iPad simulator, overridable with `UITEST_DESTINATION`.

## Risks / Trade-offs

- [Mac UI tests take over the mouse and keyboard] → documented; the script says so before starting.
- [First Mac run asks for a password to enable UI automation] → documented; not bypassed.
- [The test apps are new to macOS and hold no permissions] → tests need none and click no prompt.
- [The receiver under test advertises on the network and listens on its usual port] → quit other receivers first.
- [The permission-guidance branch changes the sender panel] → only the sender page object may need updating.
