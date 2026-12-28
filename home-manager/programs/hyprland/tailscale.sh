#!/usr/bin/env bash
set -uo pipefail

label_of() {
  jq -r '(.tailnet // "") as $t
    | if $t == "" then (.nickname // .account // .id)
      elif $t == .account then "personal  (\($t))"
      else $t end'
}

network_kind() {
  case $1 in
  *@*) echo personal ;;
  headscale.*) echo headscale ;;
  *) echo shared ;;
  esac
}

network_icon() {
  case $1 in
  personal) echo person ;;
  headscale) echo drive ;;
  *) echo globe ;;
  esac
}

menu_row() {
  local name detail
  name=$(jq -rn --arg s "$1" '$s | @html')
  detail=$(jq -rn --arg s "$2" '$s | @html')
  printf '%s\n<span size="small" alpha="60%%">%s</span>\\0icon\\x1f%s' "$name" "$detail" "$MENU_ICONS/$3.svg"
}

menu_x() {
  local x
  x=$(jq -n --argjson c "$(hyprctl cursorpos -j)" --argjson m "$(hyprctl monitors -j)" '
    ($m[] | select(.focused)) as $f
    | ($c.x - $f.x - 150) as $x
    | [[$x, 10] | max, ($f.width / $f.scale) - 310] | min | floor' 2>/dev/null)
  echo "${x:-10}"
}

notify() {
  notify-send -a Tailscale "$@"
}

toggle() {
  if [[ $(tailscale status --json 2>/dev/null | jq -r '.BackendState') == Running ]]; then
    out=$(tailscale down 2>&1) || notify -u critical "Disconnect failed" "$out"
  else
    out=$(tailscale up 2>&1) || notify -u critical "Connect failed" "$out"
  fi
}

case ${1:-status} in
status)
  st=$(tailscale status --json 2>/dev/null) || {
    printf '{"alt":"off","tooltip":"tailscaled is not running"}\n'
    exit 0
  }
  state=$(jq -r '.BackendState' <<<"$st")
  tailnet=$(jq -r '.CurrentTailnet.Name // ""' <<<"$st")
  ip=$(jq -r '.Self.TailscaleIPs[0] // ""' <<<"$st")
  online=$(jq '[.Peer // {} | .[] | select(.Online)] | length' <<<"$st")
  locked=$(tailscale lock status 2>/dev/null | grep -q 'LOCKED OUT' && echo 1)

  if [[ $state != Running ]]; then
    printf '{"alt":"off","tooltip":"Tailscale: %s — left click to pick a network, right click to connect"}\n' "$state"
  elif [[ -n $locked ]]; then
    printf '{"alt":"locked","tooltip":"%s\\nLocked out by Tailnet Lock — waiting for a signature"}\n' "$tailnet"
  else
    printf '{"alt":"%s","tooltip":"%s\\n%s · %s peers online\\nLeft click: switch network · Right click: disconnect"}\n' \
      "$(network_kind "$tailnet")" "$tailnet" "$ip" "$online"
  fi
  ;;

menu)
  profiles=$(tailscale switch --list --json 2>&1) || {
    notify -u critical "Cannot list networks" "Run once per network: sudo tailscale set --operator=$USER"
    exit 1
  }
  st=$(tailscale status --json 2>/dev/null)
  running=$(jq -r '.BackendState' <<<"$st")

  mapfile -t ids < <(jq -r '.[].id' <<<"$profiles")
  current=0
  rows=()
  for i in "${!ids[@]}"; do
    p=$(jq -c ".[$i]" <<<"$profiles")
    detail="Click to switch"
    if [[ $(jq -r '.selected' <<<"$p") == true ]]; then
      current=$i
      detail="Off"
      [[ $running == Running ]] && detail="Connected"
    fi
    icon=$(network_icon "$(network_kind "$(jq -r '.tailnet // ""' <<<"$p")")")
    rows+=("$(menu_row "$(label_of <<<"$p")" "$detail" "$icon")")
  done

  if [[ $running == Running ]]; then
    online=$(jq -r '[.Peer // {} | .[] | select(.Online)] | length | "\(.) device\(if . == 1 then "" else "s" end) online"' <<<"$st")
    rows+=("$(menu_row Disconnect "$online" power)")
  else
    rows+=("$(menu_row Connect "Tailscale is off" power)")
  fi

  idx=$(
    printf '%b\x1e' "${rows[@]}" |
      rofi -dmenu -i -p Tailscale -format i -no-custom -markup-rows -sep '\x1e' -eh 2 \
        -show-icons -no-sidebar-mode -hover-select -me-select-entry "" -me-accept-entry MousePrimary \
        -l "${#rows[@]}" -selected-row "$current" -theme "$MENU_THEME" \
        -theme-str "window { x-offset: $(menu_x)px; }"
  ) || exit 0
  [[ -z $idx ]] && exit 0

  if ((idx == ${#ids[@]})); then
    toggle
    exit 0
  fi

  id=${ids[$idx]}
  if [[ $(jq -r --arg id "$id" '.[] | select(.id == $id) | .selected' <<<"$profiles") == true ]]; then
    [[ $running == Running ]] || tailscale up >/dev/null 2>&1
    exit 0
  fi

  name=$(jq -r --arg id "$id" '.[] | select(.id == $id)' <<<"$profiles" | label_of)
  if out=$(tailscale switch "$id" 2>&1); then
    sleep 1
    if [[ $(tailscale status --json 2>/dev/null | jq -r '.BackendState') == Stopped ]]; then
      tailscale up >/dev/null 2>&1 || true
    fi
    notify "Switched network" "$name"
  else
    notify -u critical "Switch failed" "$out"
  fi
  ;;

toggle)
  toggle
  ;;

*)
  echo "usage: ${0##*/} [status|menu|toggle]" >&2
  exit 1
  ;;
esac
