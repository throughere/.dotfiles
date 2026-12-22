{
  pkgs,
  lib,
  config,
  ...
}: let
  cheatsheet = pkgs.writeShellScript "hypr-keybinds" ''
    export PATH=${lib.makeBinPath [pkgs.hyprland pkgs.jq pkgs.coreutils pkgs.less]}
    exec ${pkgs.bash}/bin/bash ${./keybinds.sh} | less -R
  '';

  keybinds = "${pkgs.alacritty}/bin/alacritty --class hypr-keybinds --title Keybinds -o window.padding.x=24 -o window.padding.y=18 -e ${cheatsheet}";

  kbLayout = toString (pkgs.writeShellScript "wayle-keyboard-layout" ''
    export PATH=${lib.makeBinPath [pkgs.fcitx5 pkgs.coreutils]}
    exec ${pkgs.bash}/bin/bash ${./keyboard-layout.sh}
  '');

  vpn = toString (pkgs.writeShellScript "wayle-vpn" ''
    export PATH=${lib.makeBinPath [pkgs.networkmanager pkgs.gawk pkgs.libnotify]}
    exec ${pkgs.bash}/bin/bash ${./vpn.sh} "$@"
  '');

  tailscale = toString (pkgs.writeShellScript "wayle-tailscale" ''
    export PATH=${lib.makeBinPath [pkgs.tailscale pkgs.jq pkgs.gnugrep pkgs.coreutils pkgs.libnotify config.programs.rofi.finalPackage]}
    exec ${pkgs.bash}/bin/bash ${./tailscale.sh} "$@"
  '');
in {
  config = lib.mkIf config.my.hyprland.enable {
    # wayle's wallpaper engine shells out to awww; without it every set fails
    # with "neither awww nor swww found in PATH".
    home.packages = [pkgs.awww];

    # The wallpaper engine shells out to awww. home.packages is not enough:
    # useUserPackages puts those in the system profile, so they only appear
    # after a system switch -- put it straight on the unit's PATH.
    systemd.user.services.wayle.Service.Environment = [
      "PATH=${lib.makeBinPath [pkgs.awww pkgs.coreutils]}:/run/current-system/sw/bin"
    ];

    services.wayle = {
      enable = true;

      settings = {
        # theme-provider stays at wayle's own, rather than matugen/wallust
        # deriving a palette from whatever variety last pulled off wallhaven.
        # hyprpaper has no transitions and cannot preload, so every variety
        # change was a hard cut. wayle crossfades instead.
        wallpaper = {
          engine-enabled = true;
          transition-type = "simple";
          transition-duration = 0.7;
          transition-fps = 60;
        };

        styling.palette = {
          bg = "#1e1e2e";
          surface = "#313244";
          elevated = "#45475a";
          fg = "#cdd6f4";
          fg-muted = "#a6adc8";
          primary = "#89b4fa";
          red = "#f38ba8";
          yellow = "#f9e2af";
          green = "#a6e3a1";
          blue = "#89b4fa";
        };

        # A transparent bar with inset module groups, so what you see are
        # floating pills rather than one long strip.
        bar = {
          location = "top";
          scale = 1.10;
          button-label-size = 1.05;
          button-icon-size = 1.05;
          background-opacity = 0;
          inset-edge = 0.3;
          inset-ends = 0.5;
          padding = 0;
          padding-ends = 0.1;

          layout = [
            {
              monitor = "*";
              left = ["hyprland-workspaces" "custom-keybinds" "custom-keyboard" "systray" "media"];
              center = ["window-title"];
              right = [
                "custom-vpn"
                "custom-tailscale"
                "network"
                "bluetooth"
                "microphone"
                "volume"
                "clock"
                "notifications"
              ];
            }
          ];
        };

        modules = {
          clock.format = "%I:%M:%S %p";

          hyprland-workspaces = {
            # off: each open window added an icon, so the left half of the bar
            # grew without bound as windows piled up
            app-icons-show = false;
            # always render 1-4, even when empty, so the group never changes width
            min-workspace-count = 4;
            monitor-specific = false;
            show-special = false;
          };

          window-title.label-max-length = 80;
          microphone.label-show = false;
          volume.label-show = false;
          media.label-show = false;

          # nm-applet duplicates the network module but cannot be stopped: it
          # is the secret agent answering work-vpn's 2FA prompt. Hide its icon.
          systray.blacklist = ["*nm-applet*" "*nm_applet*"];

          bluetooth.label-show = false;
          network.label-show = false;

          custom = [
            {
              id = "keybinds";
              command = "${pkgs.coreutils}/bin/true";
              mode = "poll";
              interval-ms = 86400000;
              label-show = false;
              icon-show = true;
              icon-name = "ld-keyboard-symbolic";
              tooltip-format = "Keybinds";
              left-click = keybinds;
            }
            {
              id = "keyboard";
              command = kbLayout;
              mode = "watch";
              icon-show = false;
              label-show = true;
              format = "{{ output }}";
              left-click = "${pkgs.fcitx5}/bin/fcitx5-remote -t";
            }
            {
              id = "vpn";
              command = "${vpn} status";
              mode = "poll";
              interval-ms = 5000;
              label-show = false;
              icon-show = true;
              icon-map = {
                connected = "ld-lock-symbolic";
                disconnected = "ld-unplug-symbolic";
                default = "ld-unplug-symbolic";
              };
              tooltip-format = "{{ tooltip }}";
              left-click = "${vpn} toggle";
            }
            {
              id = "tailscale";
              command = "${tailscale} status";
              mode = "poll";
              interval-ms = 5000;
              label-show = false;
              icon-show = true;
              icon-map = {
                personal = "ld-user-symbolic";
                headscale = "ld-hard-drive-symbolic";
                shared = "ld-globe-symbolic";
                locked = "ld-alert-triangle-symbolic";
                off = "ld-cloud-off-symbolic";
                default = "ld-cloud-off-symbolic";
              };
              left-click = "${tailscale} menu";
              right-click = "${tailscale} toggle";
              on-action = "${tailscale} status";
            }
          ];
        };
      };
    };
  };
}
