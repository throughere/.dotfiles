{
  pkgs,
  lib,
  ...
}: let
  icons = pkgs.runCommandLocal "rofi-icons" {} ''
    mkdir $out
    sed 's/#000/#fff/g' ${./icons/search.svg} > $out/search.svg

    badge() {
      {
        echo '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40">'
        echo '<circle cx="20" cy="20" r="20" fill="#fff" fill-opacity="0.16"/>'
        echo '<g transform="translate(8 8)">'
        grep -o '<path[^>]*/>' $1 | sed 's/#000/#fff/g'
        echo '</g></svg>'
      } > $out/$2.svg
    }
    for name in terminal sign-out text photo equal; do
      badge ${./icons}/$name.svg $name
    done
    for name in lock refresh power; do
      badge ${../hyprland/icons}/ios-$name-symbolic.svg $name
    done
  '';

  power = pkgs.writeShellScript "rofi-power" ''
    export PATH=${lib.makeBinPath [pkgs.hyprland pkgs.hyprlock pkgs.systemd pkgs.coreutils]}
    export ICONS=${icons}
    exec ${pkgs.bash}/bin/bash ${./power.sh} "$@"
  '';

  clipboard = pkgs.writeShellScript "rofi-clipboard" ''
    export PATH=${lib.makeBinPath [pkgs.cliphist pkgs.wl-clipboard pkgs.coreutils]}
    export ICONS=${icons}
    exec ${pkgs.bash}/bin/bash ${./clipboard.sh} "$@"
  '';
in {
  programs.rofi = {
    enable = true;
    package = pkgs.rofi;
    plugins = [pkgs.rofi-calc];
    theme = lib.mkForce {
      "@theme" = "${./theme.rasi}";
      icon-search.filename = "${icons}/search.svg";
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
      drun-display-format = "{name}";
      sort = true;
      sorting-method = "fzf";
      show-icons = true;
      sidebar-mode = true;
      terminal = "alacritty";

      run.fallback-icon = "${icons}/terminal.svg";
      dmenu.fallback-icon = "${icons}/text.svg";
      calc = {
        calc-error-color = "#f38ba8";
        fallback-icon = "${icons}/equal.svg";
        hint-result = "";
        hint-welcome = "Calculator";
      };
    };
  };
}
