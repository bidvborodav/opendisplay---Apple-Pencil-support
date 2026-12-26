#!/bin/zsh
# Build OpenDisplay One signed with your Developer ID, using the account
# signed in to Xcode (Settings > Accounts). It needs a paid membership.
#   ./sign.sh              build and sign, for this Mac
#   ./sign.sh --notarize   also have Apple notarize it, for any Mac
#   ./sign.sh --resume     collect the last upload, if the wait was cut short
#   ./sign.sh --check      show how the last app is signed; or --check <app>
# Options for a build:
#   --version 1.2.0        the app's version (default 0.0.0)
#   --team ABCDE12345      the team to sign with, if Xcode has several paid ones
set -euo pipefail
cd "$(dirname "$0")"
SCRIPT="${0:t}"

OUT="$HOME/Library/Developer/OD-single-mac-sign"
ARCHIVE="$OUT/OpenDisplay One.xcarchive"
APP="$OUT/signed/OpenDisplay One.app"
ZIP="$OUT/signed/OpenDisplay One.zip"
WAIT_MINUTES=30
CHECK_EVERY=20 # seconds
# Answers that waiting won't change: never uploaded, upload refused, app rejected.
FINAL_ANSWER="hasn't been uploaded|does not exist|agreement|[Ii]nvalid|[Rr]ejected"

usage() { sed -n '2,/^set /{/^#/s/^# \{0,1\}//p;}' "$SCRIPT"; }
die() { echo "error: $*" >&2; exit 1; }

# Run xcodebuild quietly: everything goes to a log, only errors to the screen.
xcode() {
  local log="$OUT/$1.log"; shift
  xcodebuild "$@" > "$log" 2>&1 && return
  grep 'error:' "$log" | sort -u >&2 || true
  die "xcodebuild failed. Full log: $log"
}

paid_team() {
  local teams
  teams=($(defaults export com.apple.dt.Xcode - \
    | plutil -extract IDEProvisioningTeamByIdentifier json -o - - \
    | jq -r '[.[][] | select(.isFreeProvisioningTeam | not) | .teamID] | unique[]')) || true
  (( ${#teams} )) || die "Xcode has no paid team. Sign in under Xcode > Settings > Accounts."
  (( ${#teams} == 1 )) || die "Xcode has several paid teams ($teams). Choose one with --team."
  echo "$teams"
}

# Sign the archive with Developer ID: $1 is "export" (keep it here) or "upload" (notarize).
distribute() {
  local options="$OUT/$1.plist"
  plutil -create xml1 "$options"
  plutil -insert method -string developer-id "$options"
  plutil -insert signingStyle -string automatic "$options"
  plutil -insert destination -string "$1" "$options"
  xcode "$1" -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$options" \
    -exportPath "$OUT/signed" -allowProvisioningUpdates
}

# Wait for Apple's answer, then save the app with its notarization ticket inside.
collect() {
  [[ -d "$ARCHIVE" ]] || die "Nothing to collect. Run ./sign.sh --notarize first."
  local log="$OUT/collect.log" end=$(( SECONDS + WAIT_MINUTES * 60 ))
  rm -rf "$OUT/collected"
  until xcodebuild -exportNotarizedApp -archivePath "$ARCHIVE" -exportPath "$OUT/collected" > "$log" 2>&1; do
    if grep 'error:' "$log" | grep -qE "$FINAL_ANSWER"; then
      grep 'error:' "$log" >&2
      die "Nothing to collect. Run ./sign.sh --notarize again."
    fi
    (( SECONDS < end )) || { grep 'error:' "$log" >&2 || true; die "No app from Apple yet. Try ./sign.sh --resume later."; }
    sleep $CHECK_EVERY
  done
  rm -rf "$OUT/signed"
  mv "$OUT/collected" "$OUT/signed"
  ditto -c -k --keepParent "$APP" "$ZIP"
}

check() {
  [[ -d "$1" ]] || die "No app at $1"
  codesign --verify --deep --strict "$1" || die "The signature is broken."
  codesign -dvv "$1" 2>&1 | grep -E '^(Identifier|Authority=[AD].*:|Signature=adhoc|Timestamp)' || true
  if spctl --assess "$1" 2>/dev/null; then
    echo "Opens normally on any Mac."
  else
    echo "Not notarized: another Mac will block it. Use ./sign.sh --notarize."
  fi
}

ACTION=sign VERSION=0.0.0 TEAM=
while (( $# )); do
  case "$1" in
    --notarize) ACTION=notarize ;;
    --resume)   ACTION=resume ;;
    --check)    ACTION=check; if [[ -n "${2:-}" ]]; then APP="$2"; shift; fi ;;
    --version)  VERSION="${2:?--version needs a number}"; shift ;;
    --team)     TEAM="${2:?--team needs an ID}"; shift ;;
    -h|--help)  usage; exit ;;
    *)          usage >&2; exit 64 ;;
  esac
  shift
done

if [[ $ACTION == sign || $ACTION == notarize ]]; then
  TEAM="${TEAM:-$(paid_team)}"
  mkdir -p "$OUT"
  rm -rf "$ARCHIVE" "$OUT/signed"
  echo "Building OpenDisplay One $VERSION for team $TEAM…"
  ./generate.sh > "$OUT/generate.log"
  xcode build -project OpenSidecar.xcodeproj -scheme OpenDisplayOne -configuration Release \
    -destination generic/platform=macOS -derivedDataPath "$OUT/DerivedData" \
    -archivePath "$ARCHIVE" DEVELOPMENT_TEAM="$TEAM" MARKETING_VERSION="$VERSION" archive
fi
case $ACTION in
  sign)     echo "Signing…"; distribute export ;;
  notarize) echo "Signing and uploading to Apple…"; distribute upload
            echo "Waiting for Apple, usually a few minutes. If you stop, use --resume later."; collect ;;
  resume)   collect ;;
esac
check "$APP"
echo "App: $APP"
[[ ! -f "$ZIP" || $ACTION == check ]] || echo "To copy to another Mac: $ZIP"
