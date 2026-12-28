#!/usr/bin/env bash
# rofi script mode over cliphist. Called with no argument to list entries, then
# again with the chosen line to put it back on the clipboard.
set -uo pipefail

if [[ -z ${1:-} ]]; then
  cliphist list | while IFS= read -r line; do
    text=${line#*$'\t'}
    icon=text
    [[ $text == "[[ binary data "* ]] && icon=photo
    printf '%s\0display\x1f%s\x1ficon\x1f%s/%s.svg\n' "$line" "${text//$'\x1f'/ }" "$ICONS" "$icon"
  done
else
  cliphist decode <<<"$1" | wl-copy
fi
