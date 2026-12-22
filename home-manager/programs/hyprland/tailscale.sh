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
  running=$(tailscale status --json 2>/dev/null | jq -r '.BackendState')

  mapfile -t ids < <(jq -r '.[].id' <<<"$profiles")
  mapfile -t labels < <(jq -c '.[]' <<<"$profiles" | while read -r p; do
    mark="○"
    [[ $(jq -r '.selected' <<<"$p") == true ]] && mark="●"
    echo "$mark  $(label_of <<<"$p")"
  done)

  if [[ $running == Running ]]; then
    labels+=("⏻  Disconnect")
  else
    labels+=("⏻  Connect")
  fi

  idx=$(printf '%s\n' "${labels[@]}" | rofi -dmenu -i -p Tailscale -format i -no-custom) || exit 0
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
