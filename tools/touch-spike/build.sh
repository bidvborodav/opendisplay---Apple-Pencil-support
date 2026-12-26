#!/bin/zsh
# Build the touch spike into ~/Library/Developer/OD-touch-spike.
#   ./build.sh              sign with the paid team in Xcode; this creates an
#                           App ID and a profile in that developer account
#   ./build.sh --unsigned   only compile, for --selftest and --control
#   TEAM=ABCDE12345 ./build.sh   choose the team, if Xcode has several paid ones
set -euo pipefail
DIR="${0:A:h}"
OUT="$HOME/Library/Developer/OD-touch-spike"
mkdir -p "$OUT"

if [[ "${1:-}" == --unsigned ]]; then
  DATA="$OUT/unsigned" SPIKE_ID=com.opendisplay.touchspike.unsigned
  SIGNING=(CODE_SIGNING_ALLOWED=NO)
else
  TEAM="${TEAM:-$(defaults export com.apple.dt.Xcode - \
    | plutil -extract IDEProvisioningTeamByIdentifier json -o - - \
    | jq -r '[.[][] | select(.isFreeProvisioningTeam | not) | .teamID] | unique | if length == 1 then .[0] else empty end')}"
  [[ -n "$TEAM" ]] || { echo "error: Xcode needs exactly one paid team, or set TEAM" >&2; exit 1; }
  # App IDs are unique across all accounts, so the team is part of the ID.
  DATA="$OUT/signed" SPIKE_ID="com.opendisplay.touchspike.${TEAM:l}"
  SIGNING=(DEVELOPMENT_TEAM="$TEAM" -allowProvisioningUpdates -allowProvisioningDeviceRegistration)
fi

xcodegen generate --quiet --spec "$DIR/project.yml" --project "$OUT"
xcodebuild -quiet -project "$OUT/TouchSpike.xcodeproj" -scheme TouchSpike -configuration Debug \
  -destination "platform=macOS,arch=$(uname -m)" -derivedDataPath "$DATA" \
  SPIKE_DIR="$DIR" SPIKE_BUNDLE_ID="$SPIKE_ID" "${SIGNING[@]}" build
echo "$DATA/Build/Products/Debug/OpenDisplay Touch Spike.app"
