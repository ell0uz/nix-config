{
  lib,
  leaf-markdown-viewer,
  writeShellApplication,
  coreutils,
  git,
  gum,
  jq,
  just,
  nix,
  util-linux,
}:
writeShellApplication {
  name = "nix-toolkit";
  runtimeInputs = [
    coreutils
    leaf-markdown-viewer
    git
    gum
    jq
    just
    nix
    util-linux
  ];
  text = builtins.readFile ./nix-toolkit.sh;
  meta = {
    description = "Interactive, safety-focused helpers for the nix-config flake";
    mainProgram = "nix-toolkit";
    platforms = lib.platforms.unix;
  };
}
