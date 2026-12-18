{
  lib,
  bash,
  coreutils,
  git,
  gum,
  just,
  leaf-markdown-viewer,
  nix,
  python3,
  runCommand,
  util-linux,
  makeWrapper,
}:
let
  pythonEnv = python3.withPackages (ps: [ ps.rich ]);
  runtimePath = lib.makeBinPath [
    coreutils
    git
    gum
    just
    leaf-markdown-viewer
    nix
    util-linux
  ];
in
runCommand "nix-toolkit"
  {
    nativeBuildInputs = [ makeWrapper ];
    meta = {
      description = "Interactive, safety-focused Python + Rich helpers for the nix-config flake";
      mainProgram = "nix-toolkit";
      platforms = lib.platforms.unix;
    };
  }
  ''
    mkdir -p $out/bin $out/libexec

    cp ${./nix-toolkit.py} $out/libexec/nix-toolkit.py

    cat > $out/bin/nix-toolkit <<EOF
    #!${bash}/bin/bash
    exec ${pythonEnv}/bin/python3 $out/libexec/nix-toolkit.py "\$@"
    EOF
    chmod +x $out/bin/nix-toolkit

    wrapProgram $out/bin/nix-toolkit \
      --prefix PATH : "${runtimePath}"
  ''
