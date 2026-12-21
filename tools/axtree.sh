#!/bin/zsh
# Debug aid: dump the accessibility tree of running apps with MacPaw/macapptree,
# without running a UI test.
#   tools/axtree.sh com.apple.systempreferences [bundle id...]
# The terminal needs Accessibility access. Output: build/axtree/tree.json
cd "$(dirname "$0")/.."
venv="$HOME/Library/Caches/opendisplay-axtree"
if [[ ! -f $venv/.ready ]]; then
  python3 -m venv "$venv" && "$venv/bin/pip" install -q macapptree==0.0.2 pillow &&
    touch "$venv/.ready" || exit 1
fi
mkdir -p build/axtree
exec "$venv/bin/python" -I -m macapptree.main -a "$@" --oa build/axtree/tree.json
