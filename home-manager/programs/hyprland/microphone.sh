#!/usr/bin/env bash
set -uo pipefail

last=""

report() {
  local state
  case $(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null) in
  *MUTED*) state=muted ;;
  Volume:*) state=live ;;
  *) state=missing ;;
  esac
  [[ $state == "$last" ]] && return
  last=$state
  printf '{"alt":"%s","tooltip":"Microphone: %s"}\n' "$state" "$state"
}

report
while read -r event; do
  case $event in
  *" on source #"* | *" on server"*) report ;;
  esac
done < <(pactl subscribe 2>/dev/null)
exit 1
