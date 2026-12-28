{
  lib,
  hyprlandPlugins,
  fetchFromGitHub,
  cmake,
  wayland-scanner,
  stb,
  systemd,
}:
hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hyprliquid";
  version = "0.2.1";

  src = fetchFromGitHub {
    owner = "zaregototsukai";
    repo = "hyprliquid";
    rev = "c5442379542dc5e5c91cc385e3168172dd9d5ff9";
    hash = "sha256-x+5KKFzXTwF7gXGPqh5x0i1A4o5SHVANoHHR4+eXcgM=";
  };

  patches = [./lens.patch];

  nativeBuildInputs = [cmake wayland-scanner];
  buildInputs = [stb systemd];

  env.NIX_CFLAGS_COMPILE = "-fno-gnu-unique";

  meta = {
    description = "Liquid Glass, Acrylic, Mica and Aero effects for Hyprland";
    homepage = "https://github.com/zaregototsukai/hyprliquid";
    platforms = lib.platforms.linux;
  };
}
