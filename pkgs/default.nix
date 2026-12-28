pkgs: {
  arctracker-link = pkgs.callPackage ./arctracker-link {};
  glass-icons = pkgs.callPackage ./glass-icons {};
  glass-kvantum = pkgs.callPackage ./glass-kvantum {};
  uv = pkgs.callPackage ./uv.nix {};

  # NixOS/nixpkgs#589090 (equibop 3.2.2 -> 3.3.4), vendored until it lands.
  # electron_45 only exists in unstable; 26.05 stops at electron_43. bun has to
  # come from unstable too: node-modules.nix is a fixed-output `bun install`,
  # and 26.05's bun 1.3.13 produces a different tree than the hash in the PR.
  equibop = pkgs.callPackage ./equibop/package.nix {
    electron_45 = pkgs.unstable.electron_45;
    bun = pkgs.unstable.bun;
    callPackage = pkgs.newScope {bun = pkgs.unstable.bun;};
  };

  # NixOS/nixpkgs#589125 (t3code 0.1.8 -> 0.1.17), vendored until it reaches
  # nixos-unstable. Built against unstable, which the PR was written for.
  t3code = pkgs.unstable.callPackage ./t3code/package.nix {};
}
