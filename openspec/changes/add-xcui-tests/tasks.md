# Tasks

## 1. Harness and iOS

- [ ] 1.1 Add `UITests/Support/Screen.swift`, the iOS UI test target and `UITests-iOS` scheme; verify `xcodegen generate` lists the scheme
- [ ] 1.2 Add iOS page objects and the idle/settings test; verify it passes on an iPad simulator
- [ ] 1.3 Add `tools/uitest.sh` and pnpm scripts; verify `pnpm test:ui:ios` passes and a failing assertion exits non-zero

## 2. Mac apps

- [ ] 2.1 Add the `UITest` configuration with its own bundle IDs; verify with `xcodebuild -showBuildSettings` that the Debug and Release IDs are unchanged
- [ ] 2.2 Add the sender target, scheme, page object and test; verify `pnpm test:ui:mac` passes and the app log shows no connect attempt
- [ ] 2.3 Add the receiver target, scheme, page object and test; verify `pnpm test:ui:receiver` passes
- [ ] 2.4 Run the Mac tests with `OpenDisplay Dev` open; verify it keeps running and keeps its permission grants

## 3. Integration

- [ ] 3.1 Document setup and commands in `CONTRIBUTING.md`; verify the commands run as written
- [ ] 3.2 Verify `pnpm test:ui` passes and `xcodebuild test -scheme OpenSidecarMac` still runs unit tests only
