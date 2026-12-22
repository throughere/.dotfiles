{
  lib,
  pkgs,
  config,
  ...
}: {
  home.packages = [pkgs.variety];

  # variety rewrites both files at runtime, so activation must overwrite them
  xdg.configFile = {
    "variety/ui.conf" = {
      source = ./ui.conf;
      force = true;
    };
    "variety/variety.conf" = {
      source = ./variety.conf;
      force = true;
    };

    # variety writes this itself when its "run at startup" option is set, which
    # would launch a second copy alongside the service below. Hidden=true is how
    # the XDG autostart spec says to ignore an entry.
    "autostart/variety.desktop" = {
      force = true;
      text = ''
        [Desktop Entry]
        Type=Application
        Name=Variety
        Comment=Superseded by the variety.service user unit
        Exec=${pkgs.variety}/bin/variety
        Hidden=true
      '';
    };
  };

  # A user service rather than an autostart entry, which drops the `bash -c
  # "sleep 20 && variety"` wrapper variety writes for itself. That 20s delay is
  # why the plain Plasma wallpaper was visible for the first 20 seconds of every
  # session.
  #
  # Ordering after plasma-plasmashell is the actual requirement the sleep was
  # standing in for: plasmashell owns the system tray, and variety is a tray app.
  # The short ExecStartPre remains because "plasmashell started" is not quite
  # "tray accepting clients"; 3s is enough and 20s never was necessary.
  systemd.user.services.variety = {
    Unit = {
      Description = "Variety wallpaper changer";
      After =
        ["graphical-session.target" "plasma-plasmashell.service" "time-sync.target"]
        # variety is a tray app, and under hyprland wayle is what hosts the tray.
        ++ lib.optional config.my.hyprland.enable "wayle.service";
      Wants = ["time-sync.target"];
      PartOf = ["graphical-session.target"];
    };

    Install.WantedBy = ["graphical-session.target"];

    Service = {
      ExecStartPre = [
        "${pkgs.coreutils}/bin/sleep 3"
        (toString (pkgs.writeShellScript "variety-reset-stale-failures" ''
          export PATH=${lib.makeBinPath [pkgs.python3 pkgs.coreutils pkgs.findutils]}
          exec ${pkgs.bash}/bin/bash ${./reset-stale-failures.sh}
        ''))
      ];
      ExecStart = "${pkgs.variety}/bin/variety --profile ${config.xdg.configHome}/variety/";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # Keeps ~/.config/variety/current-wallpaper pointing at the live wallpaper, so
  # plasma-manager has a stable path to aim the desktop wallpaper at (see
  # programs.plasma.workspace.wallpaper). Without it, plasma's own wallpaper
  # setting lives in the unpersisted desktop-appletsrc and every boot starts on
  # plasma's stock image until variety changes it.
  systemd.user.services.variety-current-wallpaper = {
    Unit = {
      Description = "Point a stable path at variety's current wallpaper";
      # Deliberately NOT After=wayle.service while also being WantedBy
      # hyprland-session.target: wayle starts *after* that target, so the pair
      # forms an ordering cycle and systemd resolves it by dropping wayle --
      # booting with no bar at all. Ordering after the target alone is enough,
      # and `wayle wallpaper set` just fails harmlessly if it loses the race.
      After = ["hyprland-session.target"];
      # Holding alt+shift+n trips systemd's default 5-starts-per-10s limit, and
      # once it does the unit stops running at all -- so the wallpaper silently
      # stops following variety. The white-fraction skip makes it worse by
      # asking variety for another image, which fires the .path unit again.
      StartLimitIntervalSec = 0;
    };

    # Also runs at login, not just when the .path unit fires: wayle starts with
    # no wallpaper set, so something has to apply the last one.
    Install.WantedBy = ["hyprland-session.target"];
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash ${./current-wallpaper.sh}";
      Environment = [
        "WHITE_FRACTION_SCRIPT=${./white-fraction.py}"
        # Percentage of near-white background above which a wallpaper is skipped.
        "WHITE_FRACTION_MAX=60"
        "PATH=${lib.makeBinPath ([
            (pkgs.python3.withPackages (ps: [ps.pillow]))
            pkgs.variety
            pkgs.coreutils
          ]
          ++ lib.optionals config.my.hyprland.enable [pkgs.wayle pkgs.awww])}"
      ];
    };
  };

  # plasma-manager's own wallpaper pass races plasmashell's startup and silently
  # gives up (see the script's header). This one retries, so the desktop lands on
  # variety's last wallpaper instead of plasma's stock image.
  systemd.user.services.plasma-wallpaper-restore = {
    Unit = {
      Description = "Restore variety's wallpaper into plasma at login";
      After = ["plasma-plasmashell.service" "variety-current-wallpaper.service"];
      Wants = ["variety-current-wallpaper.service"];
      PartOf = ["graphical-session.target"];
      # graphical-session.target is also what hyprland binds to, where this
      # would spend its whole 40s deadline talking to a plasmashell that is not
      # running. Negated rather than ConditionEnvironment=...=KDE so a session
      # that fails to export XDG_CURRENT_DESKTOP still gets the plasma path.
      ConditionEnvironment = "!XDG_CURRENT_DESKTOP=Hyprland";
    };

    Install.WantedBy = ["graphical-session.target"];

    Service = {
      # Deliberately not oneshot: this watches the wallpaper for up to 40s, and a
      # oneshot in graphical-session.target holds the whole target -- and so
      # variety, and everything else in the session -- until it exits.
      Type = "simple";
      ExecStart = "${pkgs.bash}/bin/bash ${./apply-plasma-wallpaper.sh}";
      Environment = ["PATH=${lib.makeBinPath [pkgs.kdePackages.qttools pkgs.coreutils]}"];
    };
  };

  # variety rewrites wallpaper.jpg.txt on every change, so watching that one file
  # is enough -- no polling.
  systemd.user.paths.variety-current-wallpaper = {
    Unit.Description = "Watch variety's current-wallpaper record";
    Path.PathChanged = "%h/.config/variety/wallpaper/wallpaper.jpg.txt";
    Install.WantedBy = ["graphical-session.target"];
  };

  home.file."Pictures/.keep".text = "Variety needs this";
}
