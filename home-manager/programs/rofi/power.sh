#!/usr/bin/env bash
# rofi script mode: session actions.
set -uo pipefail

if [[ -z ${1:-} ]]; then
  printf 'Lock\nLog out\nReboot\nPower off\n'
  exit 0
fi

case $1 in
Lock) hyprlock ;;
"Log out") hyprctl dispatch exit ;;
Reboot) systemctl reboot ;;
"Power off") systemctl poweroff ;;
esac
