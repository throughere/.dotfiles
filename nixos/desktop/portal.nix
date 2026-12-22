{
  xdg.portal = {
    enable = true;

    # extraPortals deliberately does not list xdg-desktop-portal-kde: the
    # plasma6 module already adds it, and listing it again put it in the list
    # twice, which dbus-broker logs on every start as
    #   Ignoring duplicate name 'org.freedesktop.impl.portal.desktop.kde'
    #
    # xdg-desktop-portal-gtk also ends up installed regardless, and with no
    # portals.conf either backend may answer org.freedesktop.impl.portal.Settings
    # -- which is where libadwaita and Electron apps read the dark/light
    # preference, so it decided the theme by coin flip. Pin a backend per
    # session so the answer is deterministic.
    #
    # xdg.portal.config.$desktop is written to $desktop-portals.conf and picked
    # by XDG_CURRENT_DESKTOP, so plasma (KDE) and Hyprland can disagree.
    config = {
      common.default = ["kde"];
      kde.default = ["kde"];

      # xdg-desktop-portal-hyprland implements no Settings interface at all, so
      # the dark/light answer has to come from gtk -- which reads it from the
      # dconf key set in home-manager/system/gtk.nix, not from any gtk3/gtk4
      # settings.ini.
      hyprland = {
        default = ["hyprland" "gtk"];
        "org.freedesktop.impl.portal.Settings" = ["gtk"];
        "org.freedesktop.impl.portal.Notification" = ["wayle"];
        "org.freedesktop.impl.portal.FileChooser" = ["kde"];
      };
    };
  };
}
