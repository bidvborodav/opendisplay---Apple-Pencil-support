# Proposal

## Why

Local builds of OpenDisplay One are signed ad hoc, so another Mac blocks a copied build until it is allowed by hand in System Settings > Privacy & Security. The release lanes in `fastlane/` don't cover this app and need the project's own release secrets.

## What Changes

- New `sign.sh`: builds a Release copy of OpenDisplay One, signs it with Developer ID through the account signed in to Xcode, and on request has Apple notarize it.
- Options: `--notarize`, `--resume`, `--check`, `--version`, `--team`.
- The team is read from Xcode, so no personal ID enters the repository.
- `run.sh`, the Debug apps, `project.yml` and the release lanes stay as they are.

## Capabilities

### New Capabilities

None. This is tooling; the app behaves the same (`skip_specs: true`).

### Modified Capabilities

None.

## Impact

- `sign.sh` and one note in `AGENTS.md`.
- Builds go to `~/Library/Developer/OD-single-mac-sign`, away from the Debug app.
- Notarizing uploads the app to Apple. Signing shows the account holder's name in the app's signature.
