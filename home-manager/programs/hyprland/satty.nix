{
  lib,
  config,
  ...
}: {
  config = lib.mkIf config.my.hyprland.enable {
    programs.satty = {
      enable = true;
      settings = {
        general = {
          fullscreen = true;
          output-filename = "${config.home.homeDirectory}/Pictures/Screenshots/satty-%Y-%m-%d_%H-%M-%S.png";
          save-after-copy = true;
          actions-on-right-click = ["save-to-file"];
          disable-notifications = false;
          copy-command = "wl-copy";
        };

        font.family = "MesloLGS NF";

        color-palette = {
          palette = [
            "#f38ba8"
            "#fab387"
            "#f9e2af"
            "#a6e3a1"
            "#89b4fa"
            "#cba6f7"
            "#cdd6f4"
          ];
          custom = [
            "#f5e0dc"
            "#f5c2e7"
            "#94e2d5"
            "#89dceb"
            "#b4befe"
            "#a6adc8"
            "#6c7086"
            "#313244"
            "#11111b"
          ];
        };
      };
    };

    home.file."Pictures/Screenshots/.keep".text = "satty writes here";
  };
}
