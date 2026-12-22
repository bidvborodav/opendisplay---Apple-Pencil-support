# Proposal

## Why

OpenDisplay has unit tests (`MacTests/`) but nothing that launches an app and checks what a user sees. UI regressions are only found by hand.

## What Changes

- XCUITest smoke tests for the three Apple apps: Mac sender, Mac receiver, iOS receiver.
- Page Objects: selectors and actions live in one type per screen; tests only call those.
- One command to run them locally: `pnpm test:ui` (both platforms), `test:ui:ios` (iOS Simulator) or `test:ui:mac` (macOS desktop: sender and receiver).
- An end-to-end test: the Mac sender connects to the iOS app in the Simulator and streams to it (`pnpm test:ui:e2e`).
- Permission tests (`pnpm test:ui:permissions`): page objects for System Settings and the system prompt, a read-only check of the Debug app's grants, and granting Screen Recording to the test app.
- `tools/axtree.sh`: a debug dump of accessibility trees with MacPaw/macapptree.
- A short how-to in `CONTRIBUTING.md`.

## Capabilities

### New Capabilities
- `ui-testing`: running the apps' UI tests locally, safely and with one command.

### Modified Capabilities

None.

## Impact

- New: `UITests/`, `tools/uitest.sh`.
- Edited: `project.yml` (UI test targets and their own schemes), `package.json` (scripts), `CONTRIBUTING.md`.
- No app source changes. CI is unaffected.
- Assumed: "workflows" means local run commands, not GitHub Actions.
