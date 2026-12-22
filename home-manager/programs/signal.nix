{pkgs, ...}: let
  signal = pkgs.symlinkJoin {
    name = "signal-desktop-${pkgs.signal-desktop.version}";
    paths = [pkgs.signal-desktop];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram $out/bin/signal-desktop \
        --add-flags --password-store=kwallet6
    '';
  };
in {
  home.packages = [signal];
}
