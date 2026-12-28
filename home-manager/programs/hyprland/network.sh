#!/usr/bin/env bash
# shellcheck disable=SC2016
set -uo pipefail
export LC_ALL=C.UTF-8

vpn_name=${VPN_NAME:-work-vpn}

active_vpn() {
  nmcli -t -f NAME,TYPE connection show --active 2>/dev/null |
    awk -F: '$2 == "vpn" { print $1; exit }'
}

link_state() {
  local type state name signal
  while IFS=: read -r type state name; do
    case $type:$state in
    ethernet:connected)
      printf 'wired\t%s\n' "$name"
      return
      ;;
    wifi:connected)
      signal=$(nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no 2>/dev/null | sed -n 's/^\*://p')
      printf 'wifi-%s\t%s\n' "$(((${signal:-100} + 24) / 25))" "$name"
      return
      ;;
    ethernet:connecting* | wifi:connecting*)
      printf 'connecting\tConnecting…\n'
      return
      ;;
    esac
  done < <(nmcli -t -f TYPE,STATE,CONNECTION device 2>/dev/null | sort)
  printf 'offline\tNot connected\n'
}

tailscale_state() {
  local locked=false
  tailscale lock status 2>/dev/null | grep -q 'LOCKED OUT' && locked=true
  { tailscale status --json 2>/dev/null || echo '{}'; } | jq -c --argjson locked "$locked" '
    (.BackendState == "Running") as $on
    | ([.Peer // {} | .[] | select(.Online)] | length) as $online
    | {
        on: $on,
        locked: ($on and $locked),
        tailnet: (.CurrentTailnet.Name // ""),
        detail: (
          if .BackendState == null then "Service is not running"
          elif $on and $locked then "Locked out, waiting for a signature"
          elif $on then "\($online) device\(if $online == 1 then "" else "s" end) online"
          else "Off" end
        )
      }'
}

report() {
  local link name vpn
  IFS=$'\t' read -r link name < <(link_state)
  vpn=$(active_vpn)
  tailscale_state | jq -c --arg link "$link" --arg name "$name" --arg vpn "$vpn" '{
    alt: $link,
    class: ([if .on or $vpn != "" then "tunnel" else empty end] + [if .locked then "locked" else empty end]),
    tooltip: "\($name)\nVPN: \(if $vpn == "" then "off" else $vpn end)\nTailscale: \(if .on then "\(.tailnet)" else "off" end)"
  }'
}

watch() {
  local line last="" events
  exec {events}< <(exec nmcli monitor 2>/dev/null)
  while :; do
    line=$(report)
    if [[ -n $line && $line != "$last" ]]; then
      last=$line
      printf '%s\n' "$line"
    fi
    if IFS= read -r -t 5 -u "$events" _; then
      while IFS= read -r -t 0.2 -u "$events" _; do :; done
    elif (($? <= 128)); then
      exit 1
    fi
  done
}

list() {
  local vpn profiles
  vpn=$(active_vpn)
  profiles=$(tailscale switch --list --json 2>/dev/null) || profiles='[]'
  tailscale_state | jq -c --arg name "${vpn:-$vpn_name}" --arg vpn "$vpn" --argjson profiles "$profiles" '
    ($vpn != "") as $up
    | def title:
        (.tailnet // "") as $t
        | if $t == "" then (.nickname // .account // .id)
          elif $t == .account then "Personal"
          else $t end;
      def icon:
        (.tailnet // "") as $t
        | if $t | contains("@") then "ios-person-symbolic"
          elif $t | startswith("headscale.") then "ios-drive-symbolic"
          else "ios-globe-symbolic" end;
    [
      {title: "VPN", rows: [{
        id: "vpn",
        icon: (if $up then "ios-lock-symbolic" else "ios-lock-slash-symbolic" end),
        name: $name,
        detail: (if $up then "Connected" else "Off" end),
        pending: (if $up then "Disconnecting…" else "Connecting…" end),
        active: $up
      }]},
      {title: "Tailscale", rows: ([{
        id: "tailscale",
        icon: (if .locked then "ios-warning-symbolic" elif .on then "ios-globe-symbolic" else "ios-cloud-slash-symbolic" end),
        name: (if .tailnet == "" or ($profiles | length) > 1 then "Tailscale" else .tailnet end),
        detail: .detail,
        pending: (if .on then "Disconnecting…" else "Connecting…" end),
        active: .on
      }] + if $profiles | length > 1 then [$profiles[] | {
        id: "tailscale:\(.id)",
        icon: icon,
        name: title,
        detail: "",
        pending: "Switching…",
        active: .selected,
        choice: true
      }] else [] end)}
    ]'
}

toggle_vpn() {
  local name
  name=$(active_vpn)
  if [[ -n $name ]]; then
    nmcli connection down "$name" >/dev/null 2>&1 ||
      notify-send -u critical "VPN" "Could not disconnect $name"
  else
    # work-vpn answers the TOTP prompt with AUTH_FAILED + a fresh challenge, and
    # openvpn treats that as a soft failure: it restarts itself and asks again,
    # over and over, until NetworkManager's connect timeout. Bound the attempt
    # and tear the profile down afterwards so a cancelled or wrong code stops
    # the loop instead of re-prompting.
    if ! nmcli --wait 40 connection up "$vpn_name" >/dev/null 2>&1; then
      nmcli connection down "$vpn_name" >/dev/null 2>&1 || true
      notify-send -u critical "VPN" "Could not connect $vpn_name"
    fi
  fi
}

tailscale_run() {
  local title=$1 out code
  shift
  out=$(timeout 20 tailscale "$@" 2>&1)
  code=$?
  ((code == 0)) && return
  if [[ $out == *"--operator"* || $out == *"Access denied"* ]]; then
    out="Run once per network: sudo tailscale set --operator=$USER"
  elif [[ $code == 124 && -z $out ]]; then
    out="No answer after 20 seconds"
  fi
  notify-send -a Tailscale -u critical "$title" "$out"
  return 1
}

toggle_tailscale() {
  if [[ $(tailscale_state | jq '.on') == true ]]; then
    tailscale_run "Disconnect failed" down
  else
    tailscale_run "Connect failed" up
  fi
}

selected_tailscale() {
  tailscale switch --list --json 2>/dev/null | jq -r '.[] | select(.selected) | .id'
}

switch_tailscale() {
  if [[ $(selected_tailscale) != "$1" ]]; then
    timeout 20 tailscale switch "$1" >/dev/null 2>&1
    if [[ $(selected_tailscale) != "$1" ]]; then
      notify-send -a Tailscale -u critical "Switch failed" "Could not switch to this network"
      return 1
    fi
    sleep 1
  fi
  [[ $(tailscale_state | jq '.on') == true ]] || tailscale_run "Connect failed" up
}

case ${1:-} in
watch) watch ;;
list) list ;;
activate)
  case ${2:-} in
  vpn) toggle_vpn ;;
  tailscale) toggle_tailscale ;;
  tailscale:*) switch_tailscale "${2#tailscale:}" ;;
  esac
  ;;
*)
  echo "usage: ${0##*/} watch|list|activate <id>" >&2
  exit 1
  ;;
esac
