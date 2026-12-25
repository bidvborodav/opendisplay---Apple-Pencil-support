#!/bin/zsh
# Clear a Debug app's permissions and settings, so its next start is like a
# first launch. The app need not be built. macOS has no reset for Local Network.
#   ./clean-up.sh       OpenDisplay Dev
#   ./clean-up.sh one   OpenDisplay One Dev
set -e

case "${1:-}" in
  "")  ID=com.peetzweg.opensidecar.mac.debug     NAME="OpenDisplay Dev" ;;
  one) ID=com.peetzweg.opensidecar.mac.one.debug NAME="OpenDisplay One Dev" ;;
  *)   echo "Usage: ./clean-up.sh [one]"; exit 1 ;;
esac

# A running copy would write its settings back.
while pkill -f "/$NAME.app/Contents/MacOS/"; do sleep 0.2; done

# tccutil refuses an app macOS doesn't know, e.g. one whose build was deleted.
# A stand-in app with the same ID, registered for a moment, is enough. macOS
# ignores one without an executable or in the temporary folder.
if ! tccutil reset All "$ID" 2>/dev/null; then
  LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
  STUB="$(mktemp -d ~/Library/Caches/opendisplay-clean-up.XXXXXX)/$NAME.app"
  mkdir -p "$STUB/Contents/MacOS"
  cp /usr/bin/true "$STUB/Contents/MacOS/stub"
  plutil -create xml1 "$STUB/Contents/Info.plist"
  plutil -insert CFBundleIdentifier -string "$ID" "$STUB/Contents/Info.plist"
  plutil -insert CFBundleExecutable -string stub "$STUB/Contents/Info.plist"
  plutil -insert CFBundlePackageType -string APPL "$STUB/Contents/Info.plist"
  trap '"$LSREGISTER" -u "$STUB"; rm -rf "${STUB:h}"' EXIT
  "$LSREGISTER" -f "$STUB"
  tccutil reset All "$ID"
fi

defaults delete "$ID" 2>/dev/null || true   # fails when there is nothing to delete
echo "$NAME is clean. Its next start is like a first launch."
