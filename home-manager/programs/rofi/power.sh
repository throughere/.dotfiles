#!/usr/bin/env bash
# rofi script mode: session actions.
set -uo pipefail

row() {
  printf '%s\0icon\x1f%s/%s.svg\n' "$1" "$ICONS" "$2"
}

if [[ -z ${1:-} ]]; then
  row Lock lock
  row "Log out" sign-out
  row Reboot refresh
  row "Power off" power
  exit 0
fi

case $1 in
Lock) hyprlock ;;
"Log out") hyprctl dispatch exit ;;
Reboot) systemctl reboot ;;
"Power off") systemctl poweroff ;;
esac
