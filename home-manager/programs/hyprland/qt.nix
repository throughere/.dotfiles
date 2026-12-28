{
  pkgs,
  lib,
  config,
  ...
}: let
  accent = "203,166,247";
  selection = "136,92,196";
  style = "kvantum-dark";
  theme = "CatppuccinMochaBlueTDark";
  kvantum = pkgs.glass-kvantum.override {name = theme;};

  colors = lib.mapAttrs' (group: background:
    lib.nameValuePair "Colors:${group}" ({
        BackgroundNormal = background;
        BackgroundActive = "72,54,104";
        BackgroundNegative = "92,44,58";
        BackgroundNeutral = "84,72,40";
        BackgroundPositive = "46,78,54";
        BackgroundAlternate = "42,42,48";
        DecorationFocus = accent;
        DecorationHover = accent;
        ForegroundActive = accent;
        ForegroundInactive = "162,162,172";
        ForegroundLink = accent;
        ForegroundNegative = "243,139,168";
        ForegroundNeutral = "249,226,175";
        ForegroundNormal = "242,242,245";
        ForegroundPositive = "166,227,161";
        ForegroundVisited = "180,190,254";
      }
      // lib.optionalAttrs (group == "Selection") {
        BackgroundAlternate = selection;
        ForegroundActive = "255,255,255";
        ForegroundInactive = "226,214,250";
        ForegroundNormal = "255,255,255";
      })) {
    Button = "74,74,82";
    Complementary = "27,27,31";
    Header = "27,27,31";
    Selection = selection;
    Tooltip = "38,38,44";
    View = "34,34,39";
    Window = "27,27,31";
  };

  font = family: size: weight: "${family},${toString size},-1,5,${toString weight},0,0,0,0,0,0,0,0,0,0,1";
in {
  config = lib.mkIf config.my.hyprland.enable {
    home.packages = [pkgs.glass-icons];

    xdg.configFile."Kvantum/${theme}".source = "${kvantum}/share/Kvantum/${theme}";

    wayland.windowManager.hyprland.settings.env = lib.mkAfter ["QT_STYLE_OVERRIDE,${style}"];

    programs.plasma.configFile.dolphinrc = {
      General.ShowSelectionToggle = false;
      DetailsMode = {
        IconSize = 32;
        PreviewSize = 32;
        LeftPadding = 8;
        RightPadding = 14;
      };
      PreviewSettings.Plugins = lib.concatStringsSep "," [
        "appimagethumbnail"
        "audiothumbnail"
        "blenderthumbnail"
        "comicbookthumbnail"
        "cursorthumbnail"
        "djvuthumbnail"
        "ebookthumbnail"
        "exrthumbnail"
        "ffmpegthumbs"
        "fontthumbnail"
        "gsthumbnail"
        "imagethumbnail"
        "jpegthumbnail"
        "kraorathumbnail"
        "mobithumbnail"
        "opendocumentthumbnail"
        "rawthumbnail"
        "svgthumbnail"
        "windowsexethumbnail"
        "windowsimagethumbnail"
      ];
    };

    programs.plasma.configFile.kdeglobals =
      colors
      // {
        General = {
          AccentColor = accent;
          font = font "Inter" 10 400;
          menuFont = font "Inter" 10 400;
          toolBarFont = font "Inter" 10 500;
          smallestReadableFont = font "Inter" 9 400;
          fixed = font "DejaVu Sans Mono" 10 400;
        };
        Icons.Theme = "WhiteSur-purple-dark";
        KDE.widgetStyle = lib.mkForce style;
        MainToolbarIcons.Size = 22;
        ToolbarIcons.Size = 22;
        "Toolbar style" = {
          ToolButtonStyle = "NoText";
          ToolButtonStyleOtherToolbars = "NoText";
        };
      };
  };
}
