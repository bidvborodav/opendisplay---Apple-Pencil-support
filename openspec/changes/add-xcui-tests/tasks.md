# Tasks

## 1. iOS Simulator (and shared harness)

- [x] 1.1 Add `UITests/Support/Screen.swift`, the iOS UI test target and `UITests-iOS` scheme; verify `xcodegen generate` lists the scheme
- [ ] 1.2 Add iOS page objects and the idle/settings test; verify it passes on an iPad simulator
- [ ] 1.3 Add `tools/uitest.sh` and pnpm scripts; verify `pnpm test:ui:ios` passes and a failing assertion exits non-zero

## 2. macOS desktop

- [x] 2.1 Add the `UITest` configuration with its own bundle IDs; verify with `xcodebuild -showBuildSettings` that the Debug and Release IDs are unchanged
- [x] 2.2 Add the sender target, scheme, page object and test; verify `pnpm test:ui:mac` passes and the app log shows no connect attempt
- [x] 2.3 Add the receiver target, scheme, page object and test; verify `pnpm test:ui:mac` runs both Mac apps and passes
- [x] 2.4 Refuse the receiver and end-to-end tests while a sender of the developer runs; verify the script exits with a message and leaves it running (a smoke run had let OpenDisplay Dev connect to the test receiver)

- [x] 2.5 Add System Settings and prompt page objects, the permission tests and `pnpm test:ui:permissions`; verify both tests pass
- [x] 2.6 Add the `AuthenticationSheet` page object with cancel and approve paths; verify `pnpm test:ui:permissions` passes with a person at the keyboard
- [x] 2.7 Separate page objects (`UITests/PageObjects/`) from tests (`UITests/Tests/`); verify all three UI schemes build for testing

## 3. Both platforms

- [x] 3.0 Add the end-to-end test (Mac sender to Mac receiver) and `pnpm test:ui:e2e`; verify it passes with a real stream
- [x] 3.3 Add the cable test and `pnpm test:ui:cable`; verify it passes against a second Mac over USB-C
- [ ] 3.1 Document setup and commands in `CONTRIBUTING.md`; verify the commands run as written
- [ ] 3.2 Verify `pnpm test:ui` passes and `xcodebuild test -scheme OpenSidecarMac` still runs unit tests only
