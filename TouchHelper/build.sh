#!/bin/zsh
# Build the touch helper into ~/Library/Developer/OD-touch-helper and print its path.
#   ./build.sh              sign with the paid team in Xcode; the first time, this
#                           creates an App ID and a profile in that developer account
#   ./build.sh --unsigned   only compile; macOS gives such a helper no touch screen
#   TEAM=ABCDE12345 ./build.sh   choose the team, if Xcode has several paid ones
set -euo pipefail
DIR="${0:A:h}"
OUT="$HOME/Library/Developer/OD-touch-helper"
mkdir -p "$OUT"

xcodegen generate --quiet --spec "$DIR/project.yml" --project "$OUT"
build() { # <folder> <bundle ID> <signing settings…>
  xcodebuild -quiet -project "$OUT/TouchHelper.xcodeproj" -scheme TouchHelper -configuration Debug \
    -destination "platform=macOS,arch=$(uname -m)" -derivedDataPath "$OUT/$1" \
    HELPER_DIR="$DIR" HELPER_BUNDLE_ID="$2" "${@:3}" build
}
app() { echo "$OUT/$1/Build/Products/Debug/OpenDisplay Touch.app"; }

if [[ "${1:-}" == --unsigned ]]; then
  build unsigned com.opendisplay.touchhelper.unsigned CODE_SIGNING_ALLOWED=NO
  app unsigned
  exit
fi

TEAM="${TEAM:-$(defaults export com.apple.dt.Xcode - \
  | plutil -extract IDEProvisioningTeamByIdentifier json -o - - \
  | jq -r '[.[][] | select(.isFreeProvisioningTeam | not) | .teamID] | unique | if length == 1 then .[0] else empty end')}"
[[ -n "$TEAM" ]] || { echo "error: Xcode needs exactly one paid team, or set TEAM" >&2; exit 1; }
# App IDs are unique across all accounts, so the team is part of the ID.
ID="com.opendisplay.touchhelper.${TEAM:l}"

# The newest profile for the app that allows the device; its contents go to profile.plist.
PLIST="$OUT/profile.plist"
find_profile() {
  local file
  for file in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"/*.provisionprofile(Nom); do
    security cms -D -i "$file" > "$PLIST" 2>/dev/null
    [[ "$(plutil -extract 'Entitlements.com\.apple\.application-identifier' raw "$PLIST" 2>/dev/null)" == "$TEAM.$ID" ]] || continue
    [[ "$(plutil -extract 'Entitlements.com\.apple\.developer\.hid\.virtual\.device' raw "$PLIST" 2>/dev/null)" == true ]] || continue
    PROFILE="$file"
    return 0
  done
  return 1
}

# Xcode 27.0 downloads the right profile and then refuses it: it only accepts the
# capability that Apple approves, not "(development)". So Xcode only fetches the
# profile here, and codesign signs below. macOS checks the result at launch.
PROFILE=
if ! find_profile; then
  build fetch "$ID" DEVELOPMENT_TEAM="$TEAM" -allowProvisioningUpdates \
    -allowProvisioningDeviceRegistration > "$OUT/fetch.log" 2>&1 || true
  find_profile || { grep error: "$OUT/fetch.log" >&2
    echo "error: turn on \"HID Virtual Device (development)\" for $ID, then build again" >&2; exit 1; }
fi

build signed "$ID" CODE_SIGNING_ALLOWED=NO
APP="$(app signed)"
CERT="$(plutil -extract DeveloperCertificates.0 raw "$PLIST" | base64 -d | shasum | awk '{print toupper($1)}')"
ENTITLEMENTS="$OUT/signed.entitlements"
cp "$DIR/TouchHelper.entitlements" "$ENTITLEMENTS"
plutil -insert 'com\.apple\.application-identifier' -string "$TEAM.$ID" "$ENTITLEMENTS"
plutil -insert 'com\.apple\.developer\.team-identifier' -string "$TEAM" "$ENTITLEMENTS"
cp "$PROFILE" "$APP/Contents/embedded.provisionprofile"
codesign --force --sign "$CERT" --options runtime --entitlements "$ENTITLEMENTS" "$APP"
codesign --verify --deep --strict "$APP"
echo "$APP"
