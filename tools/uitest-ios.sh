#!/bin/zsh
# UI tests of the iPhone app, in the background: no window opens, and connected devices stay out of it.
#   tools/uitest-ios.sh                      all tests
#   tools/uitest-ios.sh -only-testing:OpenDisplayiOSUITests/KeyboardUITests/testExtraKeys
set -euo pipefail
cd "$(dirname "$0")/.."
NAME="OpenDisplay UITest"   # a simulator of its own
id() { xcrun simctl list devices available -j | jq -r --arg n "$NAME" '[.devices[][] | select(.name == $n) | .udid][0] // empty' }
SIM="$(id)"
[[ -n "$SIM" ]] || SIM="$(xcrun simctl create "$NAME" "${UITEST_DEVICE:-iPhone 17}")"
./generate.sh
# Built before the simulator starts, and started before the tests: all at once overloads a small Mac.
BUILD=(-project OpenSidecar.xcodeproj -scheme UITests-iOS -destination "id=$SIM"
       -derivedDataPath "$HOME/Library/Developer/OD-uitests-ios")
xcodebuild -quiet build-for-testing $BUILD
trap 'xcrun simctl shutdown "$SIM" 2>/dev/null || true' EXIT
trap 'exit 130' INT TERM
xcrun simctl bootstatus "$SIM" -b > /dev/null
xcodebuild test-without-building $BUILD -parallel-testing-enabled NO "$@"
