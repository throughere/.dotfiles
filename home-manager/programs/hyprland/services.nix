{
  pkgs,
  lib,
  config,
  ...
}: {
  config = lib.mkIf config.my.hyprland.enable {
    services.hyprpolkitagent.enable = true;

    services.cliphist = {
      enable = true;
      allowImages = true;
    };

    # systemd.enableXdgAutostart is off (see ./default.nix), so fcitx5's own
    # autostart entry never fires here. The /run/current-system path is
    # deliberate for the same reason plasma.nix uses one: it stays valid across
    # rebuilds and always matches the fcitx5 build in systemPackages.
    systemd.user.services.fcitx5-hyprland = {
      Unit = {
        Description = "Fcitx5 input method for the hyprland session";
        PartOf = ["hyprland-session.target"];
        After = ["hyprland-session.target"];
      };

      Install.WantedBy = ["hyprland-session.target"];

      Service = {
        Type = "simple";
        ExecStart = "/run/current-system/sw/bin/fcitx5 --replace";
        Restart = "on-failure";
        RestartSec = 3;
      };
    };

    # work-vpn answers with an x-dynamic-challenge-echo (2FA authenticator
    # code), so no stored secret can satisfy it -- NetworkManager has to ask a
    # registered secret agent, and nmcli is not one. This is the piece plasma's
    # networkmanagement applet was providing; without it every `nmcli
    # connection up work-vpn` dies on "No valid secrets".
    systemd.user.services.nm-applet = {
      Unit = {
        Description = "NetworkManager applet and secret agent";
        PartOf = ["hyprland-session.target"];
        After = ["hyprland-session.target" "wayle.service"];
      };

      Install.WantedBy = ["hyprland-session.target"];

      Service = {
        Type = "simple";
        ExecStart = "${pkgs.networkmanagerapplet}/bin/nm-applet --indicator";
        Restart = "on-failure";
        RestartSec = 3;
      };
    };
  };
}
