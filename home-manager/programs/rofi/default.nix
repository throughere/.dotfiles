{
  pkgs,
  lib,
  ...
}: let
  power = pkgs.writeShellScript "rofi-power" ''
    export PATH=${lib.makeBinPath [pkgs.hyprland pkgs.hyprlock pkgs.systemd pkgs.coreutils]}
    exec ${pkgs.bash}/bin/bash ${./power.sh} "$@"
  '';

  clipboard = pkgs.writeShellScript "rofi-clipboard" ''
    export PATH=${lib.makeBinPath [pkgs.cliphist pkgs.wl-clipboard pkgs.coreutils]}
    exec ${pkgs.bash}/bin/bash ${./clipboard.sh} "$@"
  '';
in {
  programs.rofi = {
    enable = true;
    package = pkgs.rofi;
    plugins = [pkgs.rofi-calc];
    theme = lib.mkForce {
      "@theme" = "${./theme.rasi}";
    };
    extraConfig = {
      modi = "drun,run,calc,clipboard:${clipboard},filebrowser,power:${power}";
      display-drun = "Apps";
      display-run = "Run";
      display-clipboard = "Clipboard";
      display-filebrowser = "Files";
      display-calc = "Calc";
      display-power = "Power";

      # Tab cycles tabs. Tab and Shift+Tab are kb-element-next/prev by
      # default, and rofi refuses to start on a duplicate binding, so both
      # have to be cleared first.
      kb-element-next = "";
      kb-element-prev = "";
      kb-mode-next = "Tab";
      kb-mode-previous = "ISO_Left_Tab";
      drun-display-format = "{icon} {name}";
      show-icons = true;
      sidebar-mode = true;
      terminal = "alacritty";
    };
  };
}
