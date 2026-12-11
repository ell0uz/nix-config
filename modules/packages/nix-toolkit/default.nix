{ lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      package = pkgs.callPackage ./_package.nix { };
    in
    {
      packages.nix-toolkit = package;
      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        nix-toolkit =
          pkgs.runCommand "nix-toolkit-check"
            {
              nativeBuildInputs = [
                package
                pkgs.bash
                pkgs.coreutils
                pkgs.gnugrep
                pkgs.jq
                pkgs.python3
              ];
            }
            ''
              nix-toolkit --help >/dev/null
              bash ${./test.sh} ${./nix-toolkit.sh}
              touch "$out"
            '';
      };
    };
}
