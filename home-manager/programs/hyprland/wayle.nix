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

  keybinds = toString (pkgs.writeShellScript "wayle-keybinds" ''
    export PATH=${lib.makeBinPath [pkgs.hyprland pkgs.jq pkgs.alacritty]}
    if hyprctl clients -j | jq -e 'any(.class == "hypr-keybinds")' > /dev/null; then
      exec hyprctl dispatch closewindow class:hypr-keybinds
    fi
    exec alacritty --class hypr-keybinds --title Keybinds -o window.padding.x=24 -o window.padding.y=18 -e ${cheatsheet}
  '');

  kbLayout = toString (pkgs.writeShellScript "wayle-keyboard-layout" ''
    export PATH=${lib.makeBinPath [pkgs.fcitx5 pkgs.coreutils]}
    exec ${pkgs.bash}/bin/bash ${./keyboard-layout.sh}
  '');

  vpn = toString (pkgs.writeShellScript "wayle-vpn" ''
    export PATH=${lib.makeBinPath [pkgs.networkmanager pkgs.gawk pkgs.libnotify]}
    exec ${pkgs.bash}/bin/bash ${./vpn.sh} "$@"
  '');

  bundledIcons = {
    battery-0 = ["tb-battery-vertical"];
    battery-1 = ["tb-battery-vertical-1"];
    battery-2 = ["tb-battery-vertical-2"];
    battery-3 = ["tb-battery-vertical-3"];
    battery-4 = ["tb-battery-vertical-4"];
    backward = ["ld-skip-back"];
    bell = ["ld-bell"];
    bell-slash = ["ld-bell-off"];
    bluetooth = ["ld-bluetooth" "ld-bluetooth-searching"];
    bluetooth-slash = ["ld-bluetooth-off"];
    calendar = ["tb-calendar-time"];
    camera = ["ld-camera" "tb-device-computer-camera"];
    check = ["tb-check"];
    chevron-down = ["ld-chevron-down"];
    chevron-left = ["ld-chevron-left" "ld-arrow-left"];
    chevron-right = ["ld-chevron-right"];
    chevron-up = ["ld-chevron-up"];
    desktop = ["ld-monitor" "tb-device-desktop"];
    eye = ["ld-eye"];
    eye-slash = ["ld-eye-off"];
    forward = ["ld-skip-forward"];
    gamepad = ["ld-gamepad-2"];
    headphones = ["ld-headphones" "tb-headphones"];
    headset = ["tb-headset"];
    hifi = ["ld-speaker" "tb-device-speaker"];
    keyboard = ["ld-keyboard"];
    laptop = ["ld-laptop"];
    lock = ["ld-lock"];
    mic = ["ld-mic" "tb-microphone"];
    mic-slash = ["ld-mic-off"];
    mouse = ["ld-mouse"];
    music = ["ld-disc-3" "ld-music"];
    network = ["cm-wired"];
    pause = ["ld-pause"];
    phone = ["ld-smartphone" "tb-device-mobile"];
    play = ["ld-play"];
    printer = ["ld-printer"];
    refresh = ["tb-refresh"];
    repeat = ["ld-repeat"];
    repeat-1 = ["ld-repeat-1"];
    shuffle = ["ld-shuffle"];
    speaker = ["ld-volume"];
    speaker-1 = ["ld-volume-1"];
    speaker-2 = ["ld-volume-2"];
    speaker-slash = ["ld-volume-x"];
    sun = ["ld-sun"];
    tablet = ["ld-tablet"];
    tv = ["tb-device-tv"];
    warning = ["tb-alert-triangle"];
    watch = ["ld-watch"];
    wifi = ["tb-wifi" "cm-wireless-signal-excellent"];
    wifi-good = ["cm-wireless-signal-good"];
    wifi-ok = ["cm-wireless-signal-ok"];
    wifi-slash = ["tb-wifi-off" "cm-wireless-disabled"];
    wifi-weak = ["cm-wireless-signal-weak" "cm-wireless-signal-none"];
    xmark = ["ld-x"];
  };

  iconSet = pkgs.runCommandLocal "wayle-icons" {} ''
    mkdir $out
    cp ${./icons}/*.svg $out/
    ${lib.concatStrings (lib.mapAttrsToList (icon: names:
      lib.concatMapStrings (name: ''
        cp ${./icons}/ios-${icon}-symbolic.svg $out/${name}-symbolic.svg
      '')
      names)
    bundledIcons)}
  '';

  menuIcons = pkgs.runCommandLocal "tailscale-menu-icons" {} ''
    mkdir $out
    for name in person drive globe power; do
      sed 's/#000/#fff/g' ${./icons}/ios-$name-symbolic.svg > $out/$name.svg
    done
  '';

  tailscale = toString (pkgs.writeShellScript "wayle-tailscale" ''
    export PATH=${lib.makeBinPath [pkgs.tailscale pkgs.jq pkgs.gnugrep pkgs.coreutils pkgs.libnotify pkgs.hyprland config.programs.rofi.finalPackage]}
    export MENU_THEME=${./tailscale.rasi}
    export MENU_ICONS=${menuIcons}
    exec ${pkgs.bash}/bin/bash ${./tailscale.sh} "$@"
  '');

  microphone = pkgs.writeShellScript "wayle-microphone" ''
    export PATH=${lib.makeBinPath [pkgs.wireplumber pkgs.pulseaudio pkgs.pipewire]}
    exec ${pkgs.python3.withPackages (p: [p.webrtcvad])}/bin/python3 ${./microphone.py}
  '';

  wpctl = "${pkgs.wireplumber}/bin/wpctl";

  white = "#ffffff";

  appSlots = 8;

  apps = lib.importJSON ./apps.json;

  appStrip = toString (pkgs.writeShellScript "wayle-app-strip" ''
    export PATH=${lib.makeBinPath [pkgs.hyprland pkgs.jq pkgs.socat pkgs.gnugrep pkgs.coreutils]}
    exec ${pkgs.bash}/bin/bash ${./app-strip.sh} "$@"
  '');

  statusModule = {
    button-bg-color = "transparent";
    icon-color = white;
    label-show = false;
  };

  appModule = slot: {
    id = "app-${toString slot}";
    command = ''exec ${pkgs.coreutils}/bin/tail -qn1 -F "$XDG_RUNTIME_DIR/app-strip-${toString slot}"'';
    mode = "watch";
    hide-if-empty = true;
    icon-map = lib.mapAttrs (_: app: app.icon) apps // {default = "application-x-executable";};
    label-show = false;
    left-click = "${appStrip} focus ${toString slot}";
  };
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

    systemd.user.services.wayle-app-strip = {
      Unit = {
        Description = "Publishes the active workspace's windows to the wayle bar";
        PartOf = ["hyprland-session.target"];
        After = ["hyprland-session.target"];
      };

      Install.WantedBy = ["hyprland-session.target"];

      Service = {
        Type = "simple";
        ExecStart = "${appStrip} publish ${toString appSlots} ${./apps.json}";
        Restart = "on-failure";
        RestartSec = 3;
      };
    };

    xdg.configFile."wayle/styles/index.scss" = {
      source = ./wayle.scss;
      force = true;
    };

    xdg.configFile."wayle/styles/_menus.scss" = {
      source = ./menus.scss;
      force = true;
    };

    xdg.dataFile."wayle/icons/hicolor/scalable/actions" = {
      source = iconSet;
      recursive = true;
    };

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
          bg = "#11111b";
          surface = "#1e1e2e";
          elevated = "#313244";
          fg = "#cdd6f4";
          fg-muted = "#a6adc8";
          primary = "#cba6f7";
          red = "#f38ba8";
          yellow = "#f9e2af";
          green = "#a6e3a1";
          blue = "#89b4fa";
        };

        # A transparent bar with inset module groups, so what you see are
        # floating pills rather than one long strip.
        bar = {
          location = "top";
          scale = 1.20;
          button-label-size = 1.05;
          button-icon-size = 1.05;
          background-opacity = 0;
          inset-edge = 0.3;
          inset-ends = 0.5;
          padding = 0;
          padding-ends = 0.1;
          button-variant = "basic";
          button-group-background = "bg-surface-elevated";
          button-bg-opacity = 75;
          button-group-opacity = 75;

          layout = [
            {
              monitor = "*";
              left = ["hyprland-workspaces" "custom-keyboard" "systray" "media"];
              center = [
                {
                  name = "apps";
                  modules = lib.genList (slot: "custom-app-${toString slot}") appSlots;
                }
              ];
              right = [
                {
                  name = "status";
                  modules = ["custom-vpn" "custom-tailscale" "network" "bluetooth" "custom-microphone" "volume"];
                }
                "clock"
                "notifications"
              ];
            }
          ];
        };

        modules = {
          clock = {
            icon-name = "ios-calendar-symbolic";
            format = "%I:%M %p";
            icon-color = white;
            label-color = white;
          };

          hyprland-workspaces = {
            # off: each open window added an icon, so the left half of the bar
            # grew without bound as windows piled up
            app-icons-show = false;
            # always render 1-4, even when empty, so the group never changes width
            min-workspace-count = 4;
            monitor-specific = false;
            show-special = false;
            occupied-color = white;
          };

          volume =
            statusModule
            // {
              level-icons = ["ios-speaker-symbolic" "ios-speaker-1-symbolic" "ios-speaker-2-symbolic"];
              icon-muted = "ios-speaker-slash-symbolic";
              scroll-up = "${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+";
              scroll-down = "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-";
            };
          bluetooth =
            statusModule
            // {
              disabled-icon = "ios-bluetooth-slash-symbolic";
              disconnected-icon = "ios-bluetooth-symbolic";
              connected-icon = "ios-bluetooth-connected-symbolic";
              searching-icon = "ios-bluetooth-symbolic";
            };

          network =
            statusModule
            // {
              wired-connected-icon = "ios-network-symbolic";
              wired-acquiring-icon = "ios-network-symbolic";
              wired-disconnected-icon = "ios-network-slash-symbolic";
              wifi-disabled-icon = "ios-wifi-slash-symbolic";
              wifi-offline-icon = "ios-wifi-slash-symbolic";
              wifi-acquiring-icon = "ios-wifi-weak-symbolic";
              wifi-connected-icon = "ios-wifi-symbolic";
              wifi-signal-icons = ["ios-wifi-weak-symbolic" "ios-wifi-ok-symbolic" "ios-wifi-good-symbolic" "ios-wifi-symbolic"];
            };

          media = {
            icon-type = "default";
            icon-name = "ios-music-symbolic";
            icon-color = white;
            label-show = false;
          };

          notifications = {
            icon-name = "ios-bell-symbolic";
            icon-unread = "ios-bell-dot-symbolic";
            icon-dnd = "ios-bell-slash-symbolic";
            icon-color = white;
            label-color = white;
          };

          # nm-applet duplicates the network module but cannot be stopped: it
          # is the secret agent answering work-vpn's 2FA prompt. Hide its icon.
          systray = {
            blacklist = ["*nm-applet*" "*nm_applet*"];
            icon-scale = 1.05;
            item-gap = 0.7;
            internal-padding = 0.6;
            overrides = [
              {
                name = "Easy Effects";
                icon = "ios-waveform-symbolic";
                color = white;
              }
              {
                name = "Sunshine";
                icon = "ios-sun-symbolic";
                color = white;
              }
              {
                name = "TelegramDesktop";
                color = white;
              }
            ];
          };

          custom =
            [
              {
                id = "keyboard";
                command = kbLayout;
                mode = "watch";
                icon-name = "ios-keyboard-symbolic";
                icon-color = white;
                label-color = white;
                tooltip-format = "Click: switch layout · Right click: keybinds";
                left-click = "${pkgs.fcitx5}/bin/fcitx5-remote -t";
                right-click = keybinds;
              }
              (statusModule
                // {
                  id = "vpn";
                  class-format = "vpn-{{ alt }}";
                  command = "${vpn} status";
                  mode = "poll";
                  interval-ms = 5000;
                  icon-map = {
                    connected = "ios-lock-symbolic";
                    disconnected = "ios-lock-slash-symbolic";
                    default = "ios-lock-slash-symbolic";
                  };
                  tooltip-format = "{{ tooltip }}";
                  left-click = "${vpn} toggle";
                })
              (statusModule
                // {
                  id = "tailscale";
                  class-format = "tailscale-{{ alt }}";
                  command = "${tailscale} status";
                  mode = "poll";
                  interval-ms = 5000;
                  icon-map = {
                    personal = "ios-person-symbolic";
                    headscale = "ios-drive-symbolic";
                    shared = "ios-globe-symbolic";
                    locked = "ios-warning-symbolic";
                    off = "ios-cloud-slash-symbolic";
                    default = "ios-cloud-slash-symbolic";
                  };
                  left-click = "${tailscale} menu";
                  right-click = "${tailscale} toggle";
                  on-action = "${tailscale} status";
                })
              (statusModule
                // {
                  id = "microphone";
                  command = toString microphone;
                  mode = "watch";
                  restart-policy = "on-exit";
                  class-format = "microphone-{{ alt }}";
                  icon-map = {
                    live = "ios-mic-symbolic";
                    speaking = "ios-mic-symbolic";
                    default = "ios-mic-slash-symbolic";
                  };
                  left-click = "dropdown:audio";
                  middle-click = "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
                })
            ]
            ++ lib.genList appModule appSlots;
        };
      };
    };
  };
}
