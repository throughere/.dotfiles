#!/usr/bin/env bash
# wayle's keyboard-input module reads the compositor's xkb layout, which never
# changes here: fcitx5 runs with waylandFrontend and switches layouts inside
# its own input-method groups, so every hyprland keyboard stays "English (US)"
# no matter what is actually typing.
#
# Ask fcitx5 instead. Runs as a wayle `watch` module: print only on change, so
# the bar updates as fast as the poll without redrawing constantly.
set -uo pipefail

last=""
while :; do
  im=$(fcitx5-remote -n 2>/dev/null || true)
  if [[ $im != "$last" ]]; then
    last=$im
    case $im in
    keyboard-us) printf 'US\n' ;;
    keyboard-ua) printf 'UA\n' ;;
    mozc) printf 'JP\n' ;;
    "") printf '--\n' ;;
    *) printf '%s\n' "${im#keyboard-}" ;;
    esac
  fi
  sleep 0.2
done
