{
  lib,
  glow,
  writeShellApplication,
  coreutils,
  git,
  gum,
  jq,
  just,
  nix,
}:
writeShellApplication {
  name = "nix-toolkit";
  runtimeInputs = [
    coreutils
    glow
    git
    gum
    jq
    just
    nix
  ];
  text = builtins.readFile ./nix-toolkit.sh;
  meta = {
    description = "Interactive, safety-focused helpers for the nix-config flake";
    mainProgram = "nix-toolkit";
    platforms = lib.platforms.unix;
  };
}
