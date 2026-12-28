{
  services.tailscale.enable = true;
  networking.firewall.trustedInterfaces = ["tailscale0"];
  systemd.services.nscd.startLimitIntervalSec = 0;
}
