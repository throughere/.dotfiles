{
  # Unlocks kwallet with the password typed at the greeter. This only works
  # because there is no autologin: PAM has nothing to hand kwalletd when no
  # password is entered, which is what 'enable autologin' (14984c1) broke and
  # 'set up kwallet' (0662a68) papered over with prompt suppression.
  security.pam.services.sddm.kwallet.enable = true;

  services.displayManager = {
    # Pre-selected entry in the greeter, not a lock -- salo-pc also lists
    # hyprland (see hosts/desktop/hyprland.nix), and sddm remembers the last
    # session per user in /var/lib/sddm, which this host persists.
    defaultSession = "plasma";

    sddm = {
      enable = true;
      wayland.enable = true;
    };
  };
}
