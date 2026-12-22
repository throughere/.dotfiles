# The VPN "drops" for a few seconds at a time are not the VPN: openvpn never
# restarts, it just reports `read UDPv4 EHOSTUNREACH` while the wifi link is
# gone. The router advertises TP-Link on both 2.4 GHz (ch 3) and 5 GHz (ch 48)
# under one SSID, and its band steering keeps bouncing wlp11s0 between the two
# BSSIDs -- each hop is a "Connection to AP ... lost" plus ~4s of re-auth,
# which is exactly long enough to kill remmina's session.
{pkgs, ...}: {
  # rtw89 beacon loss under NM's default powersave is the other half of it.
  networking.networkmanager.wifi.powersave = false;

  # Lock the profile to 5 GHz so steering has nowhere to steer. Done with nmcli
  # rather than declaratively because the profile holds the PSK and lives in
  # /etc/NetworkManager/system-connections.
  systemd.services.wifi-pin-band = {
    wantedBy = ["multi-user.target"];
    after = ["NetworkManager.service"];
    serviceConfig.Type = "oneshot";
    script = ''
      if ${pkgs.networkmanager}/bin/nmcli connection show TP-Link >/dev/null 2>&1; then
        ${pkgs.networkmanager}/bin/nmcli connection modify TP-Link \
          802-11-wireless.band a
      fi
    '';
  };
}
