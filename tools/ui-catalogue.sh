#!/bin/zsh
# Pictures of every view of OpenDisplay One, light and dark, with the place and size of each element.
#   tools/ui-catalogue.sh <folder>                     all views, about 25 minutes
#   tools/ui-catalogue.sh <folder> app,share           only names that start like this
#   tools/ui-catalogue.sh <folder> app,share dark      and only in dark
# It uses the pointer and the keyboard, and switches the Mac to dark for a while. Quit other OpenDisplay copies first.
set -euo pipefail
OUT="${1:?folder}"; mkdir -p "$OUT"; OUT="${OUT:A}"
export TEST_RUNNER_CATALOGUE="${2:-all}" TEST_RUNNER_CATALOGUE_LOOK="${3:-}"
cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
./generate.sh
TEST=(-project OpenSidecar.xcodeproj -scheme UITests-One -destination platform=macOS
      -derivedDataPath "$HOME/Library/Developer/OD-ui-catalogue")
xcodebuild -quiet build-for-testing $TEST
STATUS=0
# No window opens on a sleeping Mac.
caffeinate -dis xcodebuild test-without-building $TEST -resultBundlePath "$TMP/run.xcresult" \
  -only-testing:OpenDisplayOneUITests/CatalogueUITests | grep -E 'error:|^Test Case' || STATUS=$?
xcrun xcresulttool export attachments --path "$TMP/run.xcresult" --output-path "$TMP/files" > /dev/null
python3 -I tools/ui-catalogue.py "$TMP/files" "$OUT"
exit $STATUS
