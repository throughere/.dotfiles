#!/usr/bin/env bash
# kwin's view_zoom_in / view_zoom_out, which plasma had on Meta+= and Meta+-.
set -euo pipefail

step=${1:?usage: zoom.sh <step>}

cur=$(hyprctl getoption cursor:zoom_factor -j | jq -r '.float')
next=$(awk -v c="$cur" -v s="$step" 'BEGIN { v = c + s; if (v < 1) v = 1; if (v > 5) v = 5; printf "%.2f", v }')

hyprctl keyword cursor:zoom_factor "$next"
