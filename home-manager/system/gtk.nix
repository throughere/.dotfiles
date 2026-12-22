{pkgs, ...}: {
  gtk = {
    enable = true;

    theme = {
      name = "Breeze-Dark";
      package = pkgs.kdePackages.breeze-gtk;
    };

    gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4.extraConfig.gtk-application-prefer-dark-theme = true;
    gtk4.theme = null;
    gtk2.force = true;
  };

  xdg.configFile = {
    "gtk-3.0/settings.ini".force = true;
    "gtk-4.0/settings.ini".force = true;
  };

  # xdg-desktop-portal-gtk answers org.freedesktop.impl.portal.Settings from
  # this dconf key, not from either settings.ini above. Under hyprland it is
  # the backend pinned for that interface (nixos/desktop/portal.nix), so
  # without this libadwaita and Electron apps render light there.
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  # kde-gtk-config's kded6 gtkconfig module rewrites ~/.config/gtk-{3,4}.0/
  # {colors,gtk}.css and the dconf key above every time any KDE app
  # dbus-activates kded6. Under hyprland that flipped every GTK app to light,
  # and the rewrite also segfaults every running GTK3 app through its file
  # monitor. The module declares load-on-demand, so kded6rc autoload=false does
  # not stop it -- the plugin is dropped in overlays/default.nix instead.
}
