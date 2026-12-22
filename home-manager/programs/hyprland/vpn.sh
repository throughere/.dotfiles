#!/usr/bin/env bash
# wayle custom module "vpn": report VPN state as JSON, or toggle the connection.
#
# wayle keys its icon-map off the `alt` field, so that is what carries the
# state; `tooltip` is pulled in by the module's tooltip-format.
#
# nm-connection-editor (the old on-click) only edits profiles, it cannot bring
# one up. work-vpn stores its secret (password-flags = 0), so nmcli can connect
# without prompting and this needs no secret agent.
set -uo pipefail

vpn_name=${VPN_NAME:-work-vpn}

active_vpn() {
  nmcli -t -f NAME,TYPE connection show --active 2>/dev/null |
    awk -F: '$2 == "vpn" { print $1; exit }'
}

case ${1:-status} in
status)
  name=$(active_vpn)
  if [[ -n $name ]]; then
    printf '{"alt":"connected","tooltip":"VPN up: %s"}\n' "$name"
  else
    printf '{"alt":"disconnected","tooltip":"VPN down — click to connect %s"}\n' "$vpn_name"
  fi
  ;;
toggle)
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
  ;;
*)
  echo "usage: ${0##*/} [status|toggle]" >&2
  exit 1
  ;;
esac
