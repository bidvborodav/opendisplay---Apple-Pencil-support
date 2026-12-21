#!/bin/zsh
# Wipe all persisted OpenDisplay state: UserDefaults (both Debug and Release
# bundle ids), caches, HTTP storage, and this Mac's install identity — for
# starting a clean debugging session or a clean install test.
#
# Does NOT touch: the app bundle itself, TCC permission grants (Screen
# Recording / Accessibility — those live in a system database this script
# has no business touching; re-grant them by hand in System Settings after
# running this if you also rebuilt with a new signature).
set -e
cd "$(dirname "$0")"

BUNDLE_IDS=(com.peetzweg.opensidecar.mac com.peetzweg.opensidecar.mac.debug)

echo "Quitting OpenDisplay if running…"
osascript -e 'quit app "OpenDisplay"' >/dev/null 2>&1 || true
pkill -x OpenDisplay >/dev/null 2>&1 || true
sleep 1

for id in "${BUNDLE_IDS[@]}"; do
  echo "Removing state for $id"
  defaults delete "$id" >/dev/null 2>&1 || true
  rm -f  ~/Library/Preferences/"$id".plist
  rm -rf ~/Library/Caches/"$id"
  rm -rf ~/Library/HTTPStorages/"$id"
  rm -rf ~/Library/Saved\ Application\ State/"$id".savedState
done

# defaults delete only drops the in-memory/CFPreferences copy in some macOS
# versions without removing the on-disk plist immediately — belt and braces.
killall cfprefsd >/dev/null 2>&1 || true

echo "Done. Fresh launch will regenerate a new installID, re-prompt for"
echo "Screen Recording / Accessibility, and start with default settings."
