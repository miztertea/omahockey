#!/bin/sh
# Everything a bug report needs, on the screen and on the clipboard. It only
# reads, and leaves out your user name and where your webhooks go.
here=$(cd "$(dirname "$0")/.." && pwd)
id=miztertea.omahockey
config=$HOME/.config/omarchy/shell.json
cache=$HOME/.cache/omarchy/$id

has() { command -v "$1" >/dev/null 2>&1; }
title() { printf '\n== %s ==\n' "$1"; }
row() { printf '%-11s %s\n' "$1" "${2:-unknown}"; }
json() { jq "$@" 2>/dev/null || echo "can't be read"; }

# Each thing once for each run of the shell, with how often and when it was last.
logs() {
  journalctl --user -t omarchy-shell -b --no-pager -o short-iso 2>/dev/null |
    grep -E 'ERROR|omahockey' | grep -vE 'outside of the config|Local plugin changed' |
    awk '{ at = $1; $1 = $2 = ""; if (!($0 in times)) order[++n] = $0; times[$0]++; last[$0] = at }
      END { for (i = 1; i <= n; i++) print last[order[i]], times[order[i]] "x" substr(order[i], 2) }' |
    sort | tail -n 40
}
crashes() {
  coredumpctl list --no-pager --no-legend --since -7days 2>/dev/null | grep -E 'quickshell|/qs( |$)' | tail -n 5
}
# Whether the league can be reached from here.
league() {
  for url in https://api-web.nhle.com/v1/schedule/now https://assets.nhle.com/logos/nhl/svg/CAR_dark.svg; do
    row "$(echo "$url" | cut -d/ -f3 | cut -d. -f1)" \
      "$(curl -sLo /dev/null --max-time 9 -w '%{http_code} in %{time_total} s' "$url")"
  done
}

report() {
  title Versions
  row OmaHockey "$(json -r .version "$here/manifest.json") $(git -C "$here" log -1 --format='%h of %cs' 2>/dev/null)"
  row changed "$(git -C "$here" status --short 2>/dev/null | wc -l) files"
  row Omarchy "$(omarchy-version 2>/dev/null) $(omarchy-version-channel 2>/dev/null)"
  row Quickshell "$(qs --version 2>/dev/null | head -n 1)"
  row Hyprland "$(hyprctl version 2>/dev/null | head -n 1 | cut -d' ' -f1,2)"
  row kernel "$(uname -r)"
  row graphics "$(lspci 2>/dev/null | grep -E 'VGA|3D|Display' | cut -d: -f3- | sed 's/^ //' | paste -sd ';')"
  for tool in curl yt-dlp ffmpeg; do
    row "$tool" "$(has $tool && { $tool --version 2>/dev/null || $tool -version; } |
      head -n 1 | cut -c1-40 || echo missing)"
  done

  title Desktop
  hyprctl monitors -j 2>/dev/null |
    json -r '.[] | "screen      \(.name) \(.width)x\(.height) at \(.scale)x, turned \(.transform)"'
  row bar "$(json -r '.bar.position // "top"' "$config")"
  row theme "$(omarchy-theme-current 2>/dev/null)"
  row font "$(omarchy-font-current 2>/dev/null)"
  row language "${LANG:-}"
  row plugins "$(ls "$HOME/.config/omarchy/plugins" 2>/dev/null | paste -sd ' ')"

  title Settings
  # Whoever has a webhook's address or token can post to it.
  json -c --arg id $id '[.. | objects | select(.id? == $id)][]
    | if has("webhooks") then .webhooks = [.webhooks[]? | objects | {service, on}] else . end' "$config"

  title State
  omarchy-shell omahockey state 2>&1 | head -c 6000

  title League
  league
  row saved "$(du -sh "$cache" 2>/dev/null | cut -f1)"

  title "Crashes this week"
  crashes
  title "Log since login"
  logs
}

# As plain words, whatever is in them.
plain() { printf '%s' "$1" | sed 's/[][\.*^$/]/\\&/g'; }
text=$(report | sed -e "s/$(plain "$HOME")/~/g" -e "s/\b$(plain "$(id -un)")\b/me/g" \
  -e 's/\x1b\[[0-9;]*m//g')
printf '%s\n' "$text"
if has wl-copy && printf '%s\n' "$text" | wl-copy 2>/dev/null; then
  printf '\nCopied. Have a look through it, then paste it in the issue.\n' >&2
fi
