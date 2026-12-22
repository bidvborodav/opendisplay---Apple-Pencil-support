# Design

## Context

`project.yml` (XcodeGen) is the source of the Xcode project; `generate.sh` builds it. The sender is a menu bar app by default. `AGENTS.md` requires stable Debug bundle IDs and signing, because macOS ties permission grants to them.

## Goals / Non-Goals

**Goals:** smoke tests, a structure that makes the next test cheap, a safe one-command run.

**Non-Goals:** CI integration, Android/Linux/Windows, Apple Pencil or touch input end-to-end, streaming to the iOS Simulator; driving the UI of a second Mac.

## Platform map

| Platform | Apps | Schemes | Command | Tasks |
|---|---|---|---|---|
| iOS Simulator | iOS receiver | `UITests-iOS` | `pnpm test:ui:ios` | group 1 |
| macOS desktop | sender, Mac receiver | `UITests-Mac`, `UITests-Receiver` | `pnpm test:ui:mac` | group 2 |

## Decisions

- **One test drives several apps.** Page objects for the sender, for System Settings (`<App name>_Toggle`) and for the Screen Recording prompt, which `com.apple.accessibility.universalAccessAuthWarn` owns.
- **Touch ID is a person's step.** Apple documents no way to simulate it on a Mac, and advises against interruption monitors for expected modals, so an `AuthenticationSheet` page object queries the sheet directly. One test cancels it (needs no person), raises it again and waits.
- **Permission tests run only on request**, so the other commands never change privacy settings.

- **End to end is one test on one desktop.** It launches the receiver (by URL, `OD_RECEIVER_APP`) and the sender, and connects over `-host 127.0.0.1 -port 9000`. The receiver gets `-receiverFullscreen "<false/>"` (a string "NO" would read as unset, which means fullscreen), shared input off, and its own name so no remembered sender matches it.

- **Cable run drives the sender only.** The receiver on the second Mac is opened by the developer and named on the command line, so no other device is ever connected. Frames are proven by the receiver statistics in the sender log.
- **Layout:** `UITests/Support/Screen.swift` (base: app handle, wait helpers), page objects in `UITests/PageObjects/{Mac,Receiver,iOS}/`, tests in `UITests/Tests/{Mac,Receiver,iOS}/`.
- **Own identity for Mac test builds.** A debug-type `UITest` configuration, used only by the `UITests-*` schemes, gives sender and receiver their own bundle ID, product name and display name (`….mac.uitest`, `….mac.receiver.uitest`), set per target in `project.yml`. macOS ties permission grants and preferences to the bundle ID, so sharing the Debug ID could knock out the grants of `OpenDisplay Dev`.
- **Separate schemes** (`UITests-Mac`, `UITests-Receiver`, `UITests-iOS`). Adding UI tests to `OpenSidecarMac` would make CI run them.
- **Launch arguments instead of test hooks.** `UserDefaults` reads them without any app change: sender `-presentation dock -autostart NO -SUEnableAutomaticChecks NO`; receiver `-SUEnableAutomaticChecks NO`; iOS `-onboardingDismissed YES`. Dock mode gives a normal window, avoiding menu bar automation.
- **Query by visible text**, only inside page objects. Alternative: accessibility identifiers, which would touch app files; add them when text proves unstable.
- **Read-only smoke tests.** They change no setting, so each run starts the same.
- **Separate build folder** `~/Library/Developer/Xcode/DerivedData/OpenDisplay-UITests`, so the app `run.sh` launches is never rebuilt. It must be outside `~/Documents`: test bundles built there have failed to load.
- **One script**, `tools/uitest.sh [ios|mac|all]`, wrapped by pnpm scripts. iOS uses an iPad simulator, overridable with `UITEST_DESTINATION`.

## Risks / Trade-offs

- [Streaming needs Screen Recording for the test sender, granted by hand] → once per machine; without `DEVELOPMENT_TEAM` the ad hoc signature changes on rebuild, so the script gives the test app a stable requirement, as `run.sh` does.

- [Mac UI tests take over the mouse and keyboard] → documented; the script says so before starting.
- [First Mac run asks for a password to enable UI automation] → documented; not bypassed.
- [The test apps are new to macOS and hold no permissions] → the smoke tests need none; only the permission tests click a prompt.
- [UI automation could change another app's grant] → rows are matched by exact identifier, a prompt is clicked only when it names the test app, `tccutil reset` is always given the test bundle ID, and no password is ever typed by a test.
- [The receiver under test advertises on the network and listens on its usual port] → quit other receivers first.
- [A running sender dials any Mac receiver that appears on a direct cable, which happened during a smoke run] → the script refuses while `OpenDisplay` or `OpenDisplay Dev` runs. A sender on another Mac is out of its reach.
- [The permission-guidance branch changes the sender panel] → only the sender page object may need updating.
