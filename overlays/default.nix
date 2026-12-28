# This file defines overlays
{inputs, ...}: let
  mkUnstable = cudaSupport: final: _prev: {
    unstable = import inputs.nixpkgs-unstable {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
      config.cudaSupport = cudaSupport;
    };
  };
in {
  # This one brings our custom packages from the 'pkgs' directory
  additions = final: _prev: import ../pkgs final.pkgs;

  # This one contains whatever you want to overlay
  # You can change versions, add patches, set compilation flags, anything really.
  # https://nixos.wiki/wiki/Overlays
  modifications = final: prev: let
    hyprlandPkgs = import inputs.nixpkgs-hyprland {
      system = final.stdenv.hostPlatform.system;
    };
  in {
    inherit (hyprlandPkgs) hyprland;
    hyprliquid = hyprlandPkgs.callPackage ../pkgs/hyprliquid {};

    wayle = prev.wayle.overrideAttrs (old: {
      patches = (old.patches or []) ++ [../pkgs/wayle/menus.patch ../pkgs/wayle/tunnels.patch ../pkgs/wayle/rows.patch];
      doCheck = false;
    });

    # example = prev.example.overrideAttrs (oldAttrs: rec {
    # ...
    # });

    # kde-gtk-config's kded6 gtkconfig module rewrites
    # ~/.config/gtk-{3,4}.0/{colors,gtk}.css and the GNOME color-scheme dconf
    # key whenever any KDE app dbus-activates kded6 (opening a file from
    # dolphin does). The rewrite trips every running GTK3 app's file monitor
    # and segfaults it, and under hyprland it also flips them all to light.
    # The module declares load-on-demand, so kded6rc autoload=false cannot stop
    # it, and plasma6's excludePackages only filters its optionalPackages list.
    # Drop just the kded plugin; the kcm and the rest of the package stay.
    kdePackages =
      prev.kdePackages
      // {
        kde-gtk-config = prev.kdePackages.kde-gtk-config.overrideAttrs (old: {
          postInstall =
            (old.postInstall or "")
            + ''
              rm "$out/lib/qt-6/plugins/kf6/kded/gtkconfig.so"
            '';
        });
      };
  };

  # When applied, the unstable nixpkgs set (declared in the flake inputs) will
  # be accessible through 'pkgs.unstable'.
  # Two variants: hosts pick one via the cudaSupport flag in flake.nix
  # (laptop = nvidia/cuda, desktop = amd, no use for CUDA closures).
  unstable-packages = mkUnstable false;
  unstable-packages-cuda = mkUnstable true;
}
