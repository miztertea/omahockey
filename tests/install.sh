#!/bin/sh
# Put this checkout in place of the installed plugin and restart the shell, which
# keeps a plugin's old QML until it does. `omarchy plugin update` won't touch the
# result: to go back to the published one, remove it and add it again.
set -e
src=$(cd "$(dirname "$0")/.." && pwd)
dst=$HOME/.config/omarchy/plugins/miztertea.omahockey
omarchy plugin validate "$src"
mkdir -p "$dst"
rsync -a --delete --exclude=/.git --exclude=/.github --include=/docs/logo.png --exclude='/docs/*' --exclude=/tests --exclude=/tools/springs.js \
  --exclude=/recordings "$src"/ "$dst"/
since=$(date '+%Y-%m-%d %H:%M:%S')
omarchy restart shell

# Say so if it didn't come up, with what the shell had to say about it.
n=0
until omarchy-shell omahockey state >/dev/null 2>&1; do
  n=$((n + 1))
  [ $n -lt 20 ] || { echo "omahockey did not load" >&2; failed=1; break; }
  sleep 0.5
done
sleep 1
journalctl --user -t omarchy-shell --since "$since" --no-pager -o cat |
  grep -A1 -E '(WARN|ERROR).*omahockey|omahockey.*(Error|unavailable)' | grep -v 'outside of the config folder' || true
exit ${failed:-0}
