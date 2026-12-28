#!/bin/zsh
# Start the Mac sender app. The phone app must be running (it listens on
# :9000); USB connectivity goes through macOS's built-in usbmuxd — no tunnel
# tool needed. The Mac app retries until the device shows up.
set -e
cd "$(dirname "$0")"

# `./run.sh one` builds and starts the one Mac app instead (target OpenDisplayOne).
if [[ "${1:-}" == one ]]; then
  APP="${ONE_BUILD:-$HOME/Library/Developer/OD-single-mac-one}/Build/Products/Debug/OpenDisplay One Dev.app"
  ID=com.peetzweg.opensidecar.mac.one.debug SCHEME=OpenDisplayOne NAME="OpenDisplay One Dev"
  ENTITLEMENTS=MacReceiver/OpenSidecarMacReceiver.entitlements
  ./generate.sh
  xcodebuild -quiet -project OpenSidecar.xcodeproj -scheme $SCHEME -configuration Debug \
    -destination platform=macOS -derivedDataPath "${APP%%/Build/Products/*}" build
  # Real touch needs a helper with a restricted entitlement, and only a paid team can sign it.
  # The app works without it. An app with a real signature is left alone: a new file would break it.
  rm -rf "$APP/Contents/Helpers"
  if ! codesign -dv "$APP" 2>&1 | grep -q 'Signature=adhoc'; then
    echo "No touch helper: this app has a real signature."
  elif HELPER="$(TouchHelper/build.sh)"; then
    mkdir "$APP/Contents/Helpers"
    ditto "$HELPER" "$APP/Contents/Helpers/${HELPER:t}"
    RESIGN=1
  else
    echo "No touch helper: fingers stay a simulated mouse."
  fi
else
  APP="build/Build/Products/Debug/OpenDisplay Dev.app"
  ID=com.peetzweg.opensidecar.mac.debug SCHEME=OpenSidecarMac NAME="OpenDisplay Dev"
  ENTITLEMENTS=Mac/OpenSidecarMac.entitlements
fi
if [[ ! -d "$APP" ]]; then
  echo "Mac app not built — run: xcodegen generate && xcodebuild -project OpenSidecar.xcodeproj -scheme $SCHEME -configuration Debug -derivedDataPath ${APP%%/Build/Products/*} build"
  exit 1
fi

# With no Apple Development identity installed, Xcode signs each build ad hoc.
# Its default designated requirement is the binary's changing cdhash, which
# makes macOS forget Screen Recording after every rebuild. Give the Debug app
# one stable requirement based on its already-distinct bundle identifier.
# A real development signature is left untouched.
STABLE_REQUIREMENT='designated => identifier "'$ID'"'
if codesign -dv "$APP" 2>&1 | grep -q 'Signature=adhoc' \
    && { [[ -n "${RESIGN:-}" ]] || ! codesign -d -r- "$APP" 2>&1 | grep -Fq "$STABLE_REQUIREMENT"; }; then
  codesign --force --sign - \
    --requirements "=$STABLE_REQUIREMENT" \
    --entitlements "$ENTITLEMENTS" \
    "$APP"
  codesign --verify --deep --strict "$APP"
fi

open "$APP"
echo "$NAME running — logs at ~/Library/Logs/$NAME/opendisplay.log."
