{
  pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.my.hypridle;
  wallpaper = "${config.home.homeDirectory}/.config/variety/current-wallpaper";
in {
  options.my.hypridle = {
    displayTimeout = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = 3600;
      description = "Seconds of idle before the displays go off. null disables.";
    };

    shutdownTimeout = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = 7200;
      description = "Seconds of idle before the host powers off. null disables.";
    };
  };

  config = lib.mkIf config.my.hyprland.enable {
    programs.hyprlock = {
      enable = true;

      settings = {
        general = {
          hide_cursor = true;
          grace = 0;
          ignore_empty_input = true;
        };

        background = [
          {
            path = wallpaper;
            blur_passes = 3;
            blur_size = 8;
            brightness = 0.6;
            vibrancy = 0.17;
          }
        ];

        input-field = [
          {
            size = "320, 56";
            position = "0, -40";
            halign = "center";
            valign = "center";
            outline_thickness = 2;
            dots_size = 0.26;
            dots_spacing = 0.3;
            rounding = 14;
            outer_color = "rgba(89b4faff)";
            inner_color = "rgba(30, 30, 46, 0.8)";
            font_color = "rgb(cdd6f4)";
            check_color = "rgba(cba6f7ff)";
            fail_color = "rgba(f38ba8ff)";
            placeholder_text = "";
            fail_text = "$FAIL ($ATTEMPTS)";
            fade_on_empty = false;
          }
        ];

        label = [
          {
            text = "$TIME";
            font_size = 92;
            font_family = "DejaVu Sans";
            color = "rgba(cdd6f4ff)";
            position = "0, 170";
            halign = "center";
            valign = "center";
            shadow_passes = 2;
          }
          {
            text = ''cmd[update:60000] date +"%A, %B %d"'';
            font_size = 22;
            font_family = "DejaVu Sans";
            color = "rgba(a6adc8ff)";
            position = "0, 90";
            halign = "center";
            valign = "center";
            shadow_passes = 2;
          }
        ];
      };
    };

    # hypridle.conf is read once at start and its unit does
    # not change when the config does.
    xdg.configFile."hypr/hypridle.conf".onChange = "${pkgs.systemd}/bin/systemctl --user try-restart hypridle.service";

    services.hypridle = {
      enable = true;

      settings = {
        general = {
          lock_cmd = "${pkgs.procps}/bin/pidof hyprlock || ${pkgs.hyprlock}/bin/hyprlock";
          before_sleep_cmd = "${pkgs.systemd}/bin/loginctl lock-session";
          after_sleep_cmd = "${pkgs.hyprland}/bin/hyprctl dispatch dpms on";
        };

        listener =
          lib.optional (cfg.displayTimeout != null) {
            timeout = cfg.displayTimeout;
            on-timeout = "${pkgs.hyprland}/bin/hyprctl dispatch dpms off";
            on-resume = "${pkgs.hyprland}/bin/hyprctl dispatch dpms on";
          }
          ++ lib.optional (cfg.shutdownTimeout != null) {
            timeout = cfg.shutdownTimeout;
            on-timeout = "${pkgs.systemd}/bin/systemctl poweroff";
          };
      };
    };
  };
}
