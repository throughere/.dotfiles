#!/usr/bin/env bash
# rofi script mode over cliphist. Called with no argument to list entries, then
# again with the chosen line to put it back on the clipboard.
set -uo pipefail

if [[ -z ${1:-} ]]; then
  cliphist list
else
  cliphist decode <<<"$1" | wl-copy
fi
