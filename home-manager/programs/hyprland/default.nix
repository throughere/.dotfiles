{
  pkgs,
  lib,
  config,
  ...
}: let
  terminal = "${pkgs.alacritty}/bin/alacritty";
  rofi = "${config.programs.rofi.finalPackage}/bin/rofi";
  hyprctl = "${pkgs.hyprland}/bin/hyprctl";
  wpctl = "${pkgs.wireplumber}/bin/wpctl";

  script = name: runtimeInputs:
    toString (pkgs.writeShellScript name ''
      export PATH=${lib.makeBinPath runtimeInputs}
      exec ${pkgs.bash}/bin/bash ${./. + "/${name}.sh"} "$@"
    '');

  grid = script "grid-workspace" [pkgs.hyprland pkgs.jq];
  zoom = script "zoom" [pkgs.hyprland pkgs.jq pkgs.gawk];

  varietyPrevious = toString (pkgs.writeShellScript "variety-previous.sh" "variety --resume && variety -p");
  varietyNext = toString (pkgs.writeShellScript "variety-next.sh" "variety --resume && variety -n");
  varietyBlack = toString (pkgs.writeShellScript "variety-black.sh" "variety --pause && variety --set ~/Pictures/black.jpg");

  # grimblast over hyprshot, for --freeze: the screen stops moving while you
  # drag a selection. Neither tool wraps its own dependencies, so the PATH
  # below is exhaustive (grimblast also shells out to xargs and pidof).
  screenshot = pkgs.writeShellScript "hypr-screenshot" ''
    export PATH=${lib.makeBinPath [pkgs.grimblast pkgs.satty pkgs.wl-clipboard pkgs.coreutils pkgs.findutils pkgs.procps pkgs.jq pkgs.hyprland pkgs.grim pkgs.slurp pkgs.libnotify pkgs.hyprpicker]}
    export DEFAULT_TARGET_DIR="$HOME/Pictures/Screenshots"
    case ''${1:-copy} in
      copy) exec grimblast --notify --freeze copysave area ;;
      edit) exec grimblast --freeze save area - | satty --filename - --fullscreen ;;
      screen) exec grimblast --notify copysave screen ;;
    esac
  '';
in {
  # The whole ./hyprland directory is auto-imported into salo-laptop too, which
  # stays on plasma -- without this it would still pull wayle, hyprlock,
  # hypridle and the rest into that profile.
  options.my.hyprland.enable = lib.mkEnableOption "the hyprland session";

  config = lib.mkIf config.my.hyprland.enable {
    # catppuccin.enable in home-manager/system/theme.nix turns these on as soon
    # as the programs below exist, and it fights the config in this directory:
    #   hyprland  writes colors._var as a lua-inline call, which only parses
    #             under configType = "lua" -- see below for why that is not an
    #             option -- and lands in the hyprlang file as a stray
    #             `colors { _var { _type=lua-inline } }` block
    #   hyprlock  sources a full theme, so its background/input-field/labels
    #             are drawn on top of the ones set in ./lock.nix -- two clocks,
    #             two dates, two password boxes
    #
    catppuccin = {
      hyprland.enable = false;
      hyprlock.enable = false;
    };

    # Gates every wayland service in this directory (wayle, hypridle,
    # hyprpaper, hyprpolkitagent, cliphist) onto the target hyprland itself
    # starts, instead of graphical-session.target which plasma starts too.
    # Nothing else in this config reads this option.
    wayland.systemd.target = "hyprland-session.target";

    wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = true;

      # programs.hyprland already puts xdg-desktop-portal-hyprland in
      # xdg.portal.extraPortals (hosts/desktop/hyprland.nix). Letting this
      # module install a second copy into the user profile is not just a
      # duplicate: xdg-desktop-portal reads *.portal from the first
      # XDG_DATA_DIRS entry that has an xdg-desktop-portal/portals dir and
      # stops there, so the profile's lone hyprland.portal hid gtk.portal and
      # kde.portal in /run/current-system/sw/share -- leaving the session with
      # no Settings and no FileChooser backend at all.
      portalPackage = null;

      # NOT "lua", which is the 26.05 default. home-manager's lua generator is
      # a generic attrs -> hl.<name>(...) mapper and does not implement
      # hyprland's actual lua API: real binds are
      # hl.bind("SUPER + Q", hl.dsp.exec_cmd(term), {locked = true}), not the
      # hyprlang string it emits, and hl.bindl/bindle/bindr/bindm do not exist.
      # `exec-once` is worse -- it renders as `hl.exec-once(...)`, which lua
      # parses as subtraction and refuses to compile, so the whole file is
      # dropped and hyprland silently falls back to its defaults.
      configType = "hyprlang";

      # Deliberately off. The generator ignores X-KDE-autostart-condition, so
      # plasma-manager-autostart.desktop would run here, drive its panel and
      # wallpaper scripts at a plasmashell that is not running, and end by
      # restarting whatever landed in its services_to_restart file. fcitx5 gets
      # its own unit in ./services.nix instead.
      systemd.enableXdgAutostart = false;

      settings = {
        plugin = "${pkgs.hyprliquid}/lib/libhyprliquid.so";

        monitor = ",preferred,auto,1";

        env = [
          "XCURSOR_THEME,Bibata-Modern-Ice"
          "XCURSOR_SIZE,32"
          "HYPRCURSOR_THEME,Bibata-Modern-Ice"
          "HYPRCURSOR_SIZE,32"
        ];

        exec-once = [
          "${hyprctl} setcursor Bibata-Modern-Ice 32"
          "${hyprctl} dismissnotify"
        ];

        general = {
          gaps_in = 5;
          gaps_out = 10;
          border_size = 2;
          "col.active_border" = "rgba(cba6f7ee)";
          "col.inactive_border" = "rgba(313244aa)";
          layout = "scrolling";
          resize_on_border = true;
          allow_tearing = true;
        };

        decoration = {
          rounding = 16;
          active_opacity = 1.0;
          inactive_opacity = 0.94;
          blur = {
            enabled = true;
            size = 8;
            passes = 4;
            new_optimizations = true;
            ignore_opacity = true;
            popups = true;
            popups_ignorealpha = 0.02;
          };
          shadow = {
            enabled = true;
            range = 20;
            render_power = 3;
            color = "rgba(11111baa)";
          };
        };

        animations = {
          enabled = true;
          bezier = [
            "easeOutQuint,0.23,1,0.32,1"
            "easeInOutCubic,0.65,0.05,0.36,1"
          ];
          animation = [
            "windowsIn,1,4,easeOutQuint,popin 80%"
            "windowsOut,1,4,easeOutQuint,popin 80%"
            "windowsMove,1,4,easeInOutCubic,slide"
            "fade,1,4,easeOutQuint"
            "workspaces,1,2,easeInOutCubic,slidefadevert 20%"
            "border,1,6,easeOutQuint"
            "layersOut,0"
            "fadeLayersOut,0"
            "fadePopupsOut,0"
          ];
        };

        input = {
          kb_layout = "us,ua";
          # plasma had "Switch to Next Keyboard Layout" unbound and only the two
          # explicit per-layout shortcuts below, so no grp: toggle here either.
          kb_options = "";
          follow_mouse = 1;
          numlock_by_default = true;
          touchpad.natural_scroll = false;
        };

        cursor = {
          inactive_timeout = 5;
          hide_on_key_press = true;
        };

        misc = {
          disable_hyprland_logo = true;
          disable_splash_rendering = true;
          force_default_wallpaper = 0;
          focus_on_activate = true;
        };

        xwayland.force_zero_scaling = true;

        scrolling = {
          column_width = 1.0;
          follow_focus = true;
          fullscreen_on_one_column = true;
        };

        bind = [
          "ALT, T, exec, ${terminal}"
          "ALT SHIFT, P, exec, ${varietyPrevious}"
          "ALT SHIFT, N, exec, ${varietyNext}"
          "ALT SHIFT, B, exec, ${varietyBlack}"

          "SUPER, C, killactive"
          "ALT, F4, forcekillactive"
          "SUPER, V, togglefloating"
          "SUPER, M, fullscreen, 0"
          "SUPER, P, pseudo"

          # scrolling layout, on alt rather than super. Plain alt+arrow is left
          # alone: browsers use it for back/forward and hyprland would grab it.
          "ALT CTRL, left, layoutmsg, swapcol l"
          "ALT CTRL, right, layoutmsg, swapcol r"
          "ALT CTRL, up, layoutmsg, consume_or_expel prev"
          "ALT CTRL, down, layoutmsg, consume_or_expel next"
          "ALT, equal, layoutmsg, colresize +0.05"
          "ALT, minus, layoutmsg, colresize -0.05"
          "ALT, 0, layoutmsg, colresize 0.5"
          "ALT SHIFT, 0, layoutmsg, colresize 1"

          # alt + wheel scrolls the column row, which is what the layout is
          "ALT, mouse_down, movefocus, r"
          "ALT, mouse_up, movefocus, l"
          "ALT SHIFT, mouse_down, layoutmsg, colresize -0.05"
          "ALT SHIFT, mouse_up, layoutmsg, colresize +0.05"
          "SUPER, mouse_down, exec, ${grid} right"
          "SUPER, mouse_up, exec, ${grid} left"

          "ALT SHIFT, left, movefocus, l"
          "ALT SHIFT, right, movefocus, r"
          "ALT SHIFT, up, movefocus, u"
          "ALT SHIFT, down, movefocus, d"

          "ALT, 1, workspace, 1"
          "ALT, 2, workspace, 2"
          "ALT, 3, workspace, 3"
          "ALT, 4, workspace, 4"
          "ALT, 5, workspace, 5"
          "ALT, 6, workspace, 6"
          "ALT, 7, workspace, 7"
          "ALT, 8, workspace, 8"
          "ALT, 9, workspace, 9"
          "ALT SHIFT, 1, movetoworkspace, 1"
          "ALT SHIFT, 2, movetoworkspace, 2"
          "ALT SHIFT, 3, movetoworkspace, 3"
          "ALT SHIFT, 4, movetoworkspace, 4"
          "ALT SHIFT, 5, movetoworkspace, 5"
          "ALT SHIFT, 6, movetoworkspace, 6"
          "ALT SHIFT, 7, movetoworkspace, 7"
          "ALT SHIFT, 8, movetoworkspace, 8"
          "ALT SHIFT, 9, movetoworkspace, 9"

          "ALT, Q, movefocus, l"
          "ALT, E, movefocus, r"
          "ALT, R, exec, ${grid} left"
          "ALT, F, exec, ${grid} right"
          "SUPER CTRL SHIFT, left, exec, ${grid} left move"
          "SUPER CTRL SHIFT, right, exec, ${grid} right move"

          # Fn row, F1-F5. The firmware emits these keysyms; nothing sees "Fn".
          ", XF86Explorer, exec, ${pkgs.kdePackages.dolphin}/bin/dolphin"
          ", XF86HomePage, exec, ${pkgs.firefox}/bin/firefox"
          ", XF86Calculator, exec, ${rofi} -show calc"
          ", XF86AudioStop, exec, ${rofi} -show clipboard"

          ", Print, exec, ${screenshot} copy"
          "SUPER, S, exec, ${screenshot} edit"
          "SUPER SHIFT, S, exec, ${screenshot} screen"

          "SUPER, L, exec, ${pkgs.hyprlock}/bin/hyprlock"
          "SUPER ALT, L, exit"
          "SUPER ALT, P, exec, ${pkgs.systemd}/bin/systemctl poweroff"
          "SUPER ALT, R, exec, ${pkgs.systemd}/bin/systemctl reboot"

          "SUPER ALT, equal, exec, ${zoom} 0.5"
          "SUPER ALT, minus, exec, ${zoom} -0.5"

          "SUPER, Y, exec, ${pkgs.cliphist}/bin/cliphist list | ${rofi} -dmenu -p Clipboard -display-columns 2 | ${pkgs.cliphist}/bin/cliphist decode | ${pkgs.wl-clipboard}/bin/wl-copy"
        ];

        # Meta on its own opened kickoff in plasma; bindr fires on release, which
        # is the only way to key off a bare modifier.
        bindr = [
          "SUPER, SUPER_L, exec, ${rofi} -show drun"
        ];

        bindm = [
          "SUPER, mouse:272, movewindow"
          "SUPER, mouse:273, resizewindow"
        ];

        # bindl keeps these working while hyprlock has the session.
        bindl = [
          ", XF86AudioMute, exec, ${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle"
          "SUPER, XF86AudioMute, exec, ${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
          ", XF86AudioPlay, exec, ${pkgs.playerctl}/bin/playerctl play-pause"
          ", XF86AudioNext, exec, ${pkgs.playerctl}/bin/playerctl next"
          ", XF86AudioPrev, exec, ${pkgs.playerctl}/bin/playerctl previous"
        ];

        bindle = [
          ", XF86AudioRaiseVolume, exec, ${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"
          ", XF86AudioLowerVolume, exec, ${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-"
          "SHIFT, XF86AudioRaiseVolume, exec, ${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1%+"
          "SHIFT, XF86AudioLowerVolume, exec, ${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 1%-"
        ];
      };

      extraConfig = ''
        layerrule {
            name = panel-glass
            match {
                namespace = ^(rofi|wayle-osd|wayle-notification-popup)$
            }
            blur = true
            ignore_alpha = 0.02
            hyprliquid {
                effect = liquid_glass
                corner_radius = 30
                highlight_style = 0
                glass_thickness = 40
                z_radius = 16
                glass_dispersion = true
                glass_ior = 1.5
                glass_ior_r = 1.36
                glass_ior_g = 1.5
                glass_ior_b = 1.64
                brightness = 0.38
                vdf_map_mode = 1
                vdf_map_update_policy = always
            }
        }

        layerrule {
            name = wayle-bar-glass
            match {
                namespace = ^(wayle-bar-.*)$
            }
            ignore_alpha = 0.02
            blur_popups = true
            hyprliquid {
                effect = liquid_glass
                corner_radius = 23
                highlight_style = 0
                glass_thickness = 24
                z_radius = 10
                glass_dispersion = true
                glass_ior = 1.5
                glass_ior_r = 1.36
                glass_ior_g = 1.5
                glass_ior_b = 1.64
                brightness = 0.5
                tint_color = rgba(4141411e)
                vdf_map_mode = 1
                vdf_map_update_policy = always
            }
        }

        windowrule {
            name = keybinds-popup
            match {
                class = ^(hypr-keybinds)$
            }
            float = true
            size = 1020 760
            center = true
        }

        windowrule {
            name = float-dialogs
            match {
                class = ^(pavucontrol|blueman-manager|nm-connection-editor)$
            }
            float = true
        }

        windowrule {
            name = float-polkit
            match {
                class = ^(org.kde.polkit-kde-authentication-agent-1)$
            }
            float = true
        }

        windowrule {
            name = steam-immediate
            match {
                class = ^(steam_app_.*)$
            }
            immediate = true
        }
      '';
    };

    xdg.configFile."hypr/xdph.conf".text = ''
      screencopy {
        cursor_mode = 2
      }
    '';

    home.packages = with pkgs; [
      blueman
      grim
      hyprpicker
      jq
      libnotify
      networkmanagerapplet
      playerctl
      satty
      slurp
    ];
  };
}
