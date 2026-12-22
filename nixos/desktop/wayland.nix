{
  # Force wayland when possible
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # wlroots-only knob, kept for anything else that reads it. Hyprland dropped
  # it after 0.42 in favour of cursor:no_hardware_cursors, which defaults to
  # auto-detect -- see home-manager/programs/hyprland.
  environment.sessionVariables.WLR_NO_HARDWARE_CURSORS = "1";
}
