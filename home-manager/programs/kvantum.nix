{pkgs, ...}: let
  base = pkgs.catppuccin-kvantum.override {
    accent = "blue";
    variant = "mocha";
  };
  translucent = pkgs.runCommand "catppuccin-mocha-blue-translucent" {} ''
    src=${base}/share/Kvantum/catppuccin-mocha-blue
    dst=$out/share/Kvantum/CatppuccinMochaBlueT
    mkdir -p "$dst"
    cp "$src/catppuccin-mocha-blue.svg" "$dst/CatppuccinMochaBlueT.svg"
    sed -e 's/^translucent_windows=.*/translucent_windows=true/' \
        -e 's/^blurring=.*/blurring=true/' \
        "$src/catppuccin-mocha-blue.kvconfig" > "$dst/CatppuccinMochaBlueT.kvconfig"
  '';
in {
  home.packages = [
    pkgs.kdePackages.qtstyleplugin-kvantum # Qt6 Kvantum style plugin + manager
    translucent
  ];

  xdg.configFile."Kvantum/kvantum.kvconfig".text = ''
    [General]
    theme=CatppuccinMochaBlueT
  '';

  xdg.configFile."plasma-workspace/env/kvantum.sh".text = ''
    export QT_PLUGIN_PATH="${pkgs.kdePackages.qtstyleplugin-kvantum}/lib/qt-6/plugins''${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
    export QT_STYLE_OVERRIDE=kvantum
  '';

  # Only a plasma session sources plasma-workspace/env, so hyprland needs the
  # same two exports. QT_STYLE_OVERRIDE matters more there than under plasma:
  # plasma-manager writes kdeglobals from a session autostart that does not run
  # under hyprland, so on salo-pc's wiped root there is no widgetStyle=kvantum
  # for the platform theme to read, and kvantum is also where the palette comes
  # from.
  wayland.windowManager.hyprland.settings.env = [
    "QT_PLUGIN_PATH,${pkgs.kdePackages.qtstyleplugin-kvantum}/lib/qt-6/plugins"
    "QT_STYLE_OVERRIDE,kvantum"
  ];
}
