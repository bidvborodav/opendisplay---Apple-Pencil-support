# Proposal

## Why

OpenDisplay has unit tests (`MacTests/`) but nothing that launches an app and checks what a user sees. UI regressions are only found by hand.

## What Changes

- XCUITest smoke tests for the three Apple apps: Mac sender, Mac receiver, iOS receiver.
- Page Objects: selectors and actions live in one type per screen; tests only call those.
- One command to run them locally: `pnpm test:ui` (all), or `test:ui:mac`, `test:ui:receiver`, `test:ui:ios`.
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
