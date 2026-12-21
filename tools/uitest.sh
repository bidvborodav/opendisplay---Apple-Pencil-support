#!/bin/zsh
# UI tests: tools/uitest.sh [ios|mac|e2e|all]
#   ios: the iOS Simulator. mac: the sender and receiver on this desktop.
#   e2e: the sender streams to the iOS app in the Simulator.
# UITEST_DESTINATION overrides the iOS simulator.
cd "$(dirname "$0")/.."

# Outside ~/Documents (test bundles built there have failed to load), and apart
# from build/, so the app run.sh launches is never rebuilt.
DERIVED="$HOME/Library/Developer/Xcode/DerivedData/OpenDisplay-UITests"
IOS="${UITEST_DESTINATION:-platform=iOS Simulator,name=iPad Pro 11-inch (M5)}"

# xc <action> <scheme> <destination> [options]
xc() {
  local action=$1 scheme=$2 destination=$3
  shift 3
  xcodebuild "$action" -quiet -project OpenSidecar.xcodeproj -scheme "$scheme" \
    -destination "$destination" -derivedDataPath "$DERIVED" "$@"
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
  xc test UITests-iOS "$IOS" -skip-testing:OpenDisplayiOSUITests/EndToEndUITests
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

# Two runs at once: the iOS test waits for the stream, the Mac test makes it.
e2e() {
  echo "== UI tests: end to end"
  local ios_only=-only-testing:OpenDisplayiOSUITests/EndToEndUITests
  xc build-for-testing UITests-iOS "$IOS" || return 1
  xc build-for-testing UITests-Mac "platform=macOS" && stabilize || return 1
  xc test-without-building UITests-iOS "$IOS" "$ios_only" &
  local ios_run=$! failed=0
  # The iOS app listens on the Mac's own network, port 9000.
  for _ in {1..120}; do lsof -nP -iTCP:9000 -sTCP:LISTEN >/dev/null && break; sleep 1; done
  xc test-without-building UITests-Mac "platform=macOS" \
    -only-testing:OpenDisplayMacUITests/EndToEndUITests || failed=1
  (( failed )) && kill $ios_run 2>/dev/null
  wait $ios_run || failed=1
  return $failed
}

target="${1:-all}"
case "$target" in
  ios|mac|e2e|all) ;;
  *) echo "usage: tools/uitest.sh [ios|mac|e2e|all]" >&2; exit 2 ;;
esac

if lsof -nP -iTCP:9000 -sTCP:LISTEN >/dev/null && [[ $target == (e2e|all) ]]; then
  echo "Port 9000 is in use: quit the OpenDisplay receiver that holds it." >&2
  exit 1
fi

./generate.sh || exit 1
failed=0
[[ $target == (ios|all) ]] && { ios || failed=1; }
if [[ $target == (mac|all) ]]; then
  mac_test UITests-Mac -skip-testing:OpenDisplayMacUITests/EndToEndUITests || failed=1
  mac_test UITests-Receiver || failed=1
fi
[[ $target == (e2e|all) ]] && { e2e || failed=1; }
exit $failed
