#!/bin/zsh
# UI tests: tools/uitest.sh [ios|mac|e2e|permissions|all]
#           tools/uitest.sh cable "<receiver name>"
#   permissions: grants Screen Recording to the UITest sender through System Settings.
#   ios: the iOS Simulator. mac: the sender and receiver on this desktop.
#   e2e: the sender streams to the Mac receiver on this desktop.
#   cable: the sender streams to the receiver open on a cabled second Mac.
# UITEST_DESTINATION overrides the iOS simulator.
cd "$(dirname "$0")/.."

# Outside ~/Documents (test bundles built there have failed to load), and apart
# from build/, so the app run.sh launches is never rebuilt.
DERIVED="$HOME/Library/Developer/Xcode/DerivedData/OpenDisplay-UITests"
IOS="${UITEST_DESTINATION:-platform=iOS Simulator,name=iPad Pro 11-inch (M5)}"

# xc <action> <scheme> <destination> [options]
# A test run ends with one passed/failed line, and the names of what failed.
xc() {
  local action=$1 scheme=$2 destination=$3 result="$DERIVED/Results/$2.xcresult" rc
  shift 3
  local extra=()
  [[ $action == test* ]] && { rm -rf "$result"; extra=(-resultBundlePath "$result"); }
  # With -quiet, xcodebuild reports some successful steps as errors: drop those.
  xcodebuild "$action" -quiet -project OpenSidecar.xcodeproj -scheme "$scheme" \
    -destination "$destination" -derivedDataPath "$DERIVED" $extra "$@" 2>&1 |
    grep -v "failed with exit code 0 but produced no further output"
  rc=$pipestatus[1]
  [[ $action == test* ]] && report "$scheme" "$result"
  return $rc
}

report() {
  local json i=0 text
  json=$(xcrun xcresulttool get test-results summary --path "$2" 2>/dev/null) ||
    { echo "-- $1: no test results"; return; }
  field() { plutil -extract "$1" raw -o - - <<<"$json" 2>/dev/null; }
  echo "-- $1: $(field result), $(field passedTests) passed, $(field failedTests) failed"
  while text=$(field testFailures.$i.failureText); do
    echo "   $(field testFailures.$i.testName): $text"
    (( i++ ))
  done
}

# As run.sh: an ad hoc build's requirement is its cdhash, so macOS would forget
# the Screen Recording grant on every rebuild. Give the test app a stable one.
stabilize() {
  local app="$DERIVED/Build/Products/UITest/OpenDisplay UITest.app"
  codesign -dv "$app" 2>&1 | grep -q 'Signature=adhoc' || return 0
  codesign --force --sign - \
    --requirements '=designated => identifier "com.peetzweg.opensidecar.mac.uitest"' \
    --entitlements Mac/OpenSidecarMac.entitlements "$app"
}

ios() {
  echo "== UI tests: iOS Simulator"
  xc test UITests-iOS "$IOS"
}

# mac_test <scheme> [options]
mac_test() {
  local scheme=$1
  shift
  echo "== UI tests: $scheme (takes over the mouse and keyboard)"
  xc build-for-testing "$scheme" "platform=macOS" || return 1
  [[ $scheme == UITests-Mac ]] && { stabilize || return 1; }
  xc test-without-building "$scheme" "platform=macOS" "$@"
}

# One test drives both apps.
e2e() {
  echo "== UI tests: end to end"
  xc build-for-testing UITests-Receiver "platform=macOS" || return 1
  export TEST_RUNNER_OD_RECEIVER_APP="$DERIVED/Build/Products/UITest/OpenDisplay Receiver UITest.app"
  mac_test UITests-Mac -only-testing:OpenDisplayMacUITests/EndToEndUITests
}

target="${1:-all}"
case "$target" in
  ios|mac|e2e|permissions|all) ;;
  cable) [[ -n $2 ]] || { echo 'usage: tools/uitest.sh cable "<receiver name>"' >&2; exit 2; } ;;
  *) echo "usage: tools/uitest.sh [ios|mac|e2e|permissions|all|cable <name>]" >&2; exit 2 ;;
esac

# A running sender dials any Mac receiver that shows up on a direct cable,
# the test receiver and a cabled Mac's included. Refuse rather than quit the developer's app.
if [[ $target == (mac|e2e|cable|all) ]] && pgrep -x "OpenDisplay( Dev)?" >/dev/null; then
  echo "Quit OpenDisplay and OpenDisplay Dev first: they would connect to the receiver under test." >&2
  exit 1
fi

if lsof -nP -iTCP:9000 -sTCP:LISTEN >/dev/null && [[ $target == (e2e|all) ]]; then
  echo "Port 9000 is in use: quit the OpenDisplay receiver that holds it." >&2
  exit 1
fi

./generate.sh || exit 1
failed=0
[[ $target == (ios|all) ]] && { ios || failed=1; }
if [[ $target == (mac|all) ]]; then
  mac_test UITests-Mac -skip-testing:OpenDisplayMacUITests/EndToEndUITests \
    -skip-testing:OpenDisplayMacUITests/PermissionsUITests \
    -skip-testing:OpenDisplayMacUITests/CableUITests || failed=1
  mac_test UITests-Receiver || failed=1
fi
[[ $target == (e2e|all) ]] && { e2e || failed=1; }
if [[ $target == cable ]]; then
  export TEST_RUNNER_OD_REMOTE_RECEIVER="$2"
  export TEST_RUNNER_OD_SENDER_LOG="$HOME/Library/Logs/OpenDisplay UITest/opendisplay.log"
  mac_test UITests-Mac -only-testing:OpenDisplayMacUITests/CableUITests || failed=1
fi
if [[ $target == permissions ]]; then
  echo "macOS asks for Touch ID or your password: answer it yourself, the test waits 2 minutes."
  # Always with the bundle ID: without it every app would lose the permission.
  tccutil reset ScreenCapture com.peetzweg.opensidecar.mac.uitest
  # The Debug app of the main checkout (also from a worktree), only read.
  main=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")
  export TEST_RUNNER_OD_DEV_APP="$main/build/Build/Products/Debug/OpenDisplay Dev.app"
  mac_test UITests-Mac -only-testing:OpenDisplayMacUITests/PermissionsUITests || failed=1
fi
exit $failed
