# Proposal

## Why

Refining the interface needs every view of OpenDisplay One side by side, as it looks now. The UI tests already open each sample with `-view <name>` and attach pictures, but only of a few.

## What Changes

- A UI test, `CatalogueUITests`, opens every page and state in light and dark and attaches a picture of each, with the role, name, place and size of its elements as JSON (asked for on 1 January). It is skipped in a normal run.
- `tools/ui-catalogue.sh` runs it and writes the pictures, the element files and an index page to a folder.

Out of scope: any change to the app, the two old Mac apps, the iPhone and iPad app, comparing pictures between runs.

## Impact

- `UITests/Tests/One/` and `tools/` only. No app code, no protocol change, no platform affected.
