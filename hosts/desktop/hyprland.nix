{
  lib,
  pkgs,
  ...
}: {
  # Not under ./nixos because that tree is auto-imported into salo-laptop too,
  # which stays on plasma. Adds hyprland.desktop to sessionPackages so the sddm
  # greeter lists it next to plasma; the package also ships
  # hyprland-uwsm.desktop, which needs programs.uwsm.enable -- pick plain
  # "Hyprland".
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    withUWSM = false;
    portalPackage = pkgs.unstable.xdg-desktop-portal-hyprland;
  };

  nixpkgs.overlays = [
    (_final: prev: {
      kdePackages =
        prev.kdePackages
        // {
          dolphin = prev.kdePackages.dolphin.overrideAttrs (old: {
            patches = (old.patches or []) ++ [../../pkgs/dolphin/glass.patch];
          });
        };
    })
  ];

  services.displayManager.defaultSession = lib.mkForce "hyprland";
}
