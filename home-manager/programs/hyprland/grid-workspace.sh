#!/usr/bin/env bash
# Step to the adjacent workspace without wrapping at either end, which is what
# kwin did and what `workspace e+1` does not do.
#
# Still expressed as a grid so HYPR_GRID_ROWS can bring back a 2D layout, but
# the default is one row of nine: 1 .. 9.
set -euo pipefail

cols=${HYPR_GRID_COLS:-9}
rows=${HYPR_GRID_ROWS:-1}
total=$((cols * rows))

direction=$1
action=${2:-switch}

cur=$(hyprctl activeworkspace -j | jq -r '.id')

# Scratchpads and anything outside the grid report ids we cannot do maths on.
if ((cur < 1 || cur > total)); then
  exit 0
fi

idx=$((cur - 1))
col=$((idx % cols))
row=$((idx / cols))

case $direction in
left) if ((col > 0)); then col=$((col - 1)); else exit 0; fi ;;
right) if ((col < cols - 1)); then col=$((col + 1)); else exit 0; fi ;;
up) if ((row > 0)); then row=$((row - 1)); else exit 0; fi ;;
down) if ((row < rows - 1)); then row=$((row + 1)); else exit 0; fi ;;
*)
  echo "unknown direction: $direction" >&2
  exit 1
  ;;
esac

target=$((row * cols + col + 1))

case $action in
switch) hyprctl dispatch workspace "$target" ;;
move) hyprctl dispatch movetoworkspace "$target" ;;
*)
  echo "unknown action: $action" >&2
  exit 1
  ;;
esac
