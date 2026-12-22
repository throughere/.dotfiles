{
  services.sunshine = {
    enable = true;
    openFirewall = true;
    capSysAdmin = true;
    autoStart = true;

    # Without this sunshine tries portalgrab first, which needs
    # org.freedesktop.portal.RemoteDesktop -- neither backend the hyprland
    # session pins (nixos/desktop/portal.nix) exports it, so the stored restore
    # token is unusable and every boot ended in the share picker. wlr talks to
    # zwlr_screencopy_manager_v1 directly, no portal involved.
    settings.capture = "wlr";
  };
}
