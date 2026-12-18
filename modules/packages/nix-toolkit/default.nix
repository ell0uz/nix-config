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
                pkgs.python3
              ];
            }
            ''
              nix-toolkit --help >/dev/null
              test_dir="$(mktemp -d)"
              cp ${./nix-toolkit.py} "$test_dir/nix-toolkit.py"
              cp ${./test_nix_toolkit.py} "$test_dir/test_nix_toolkit.py"
              python3 -m unittest discover -s "$test_dir" -p 'test_nix_toolkit.py'
              bash ${./test.sh} "$test_dir/nix-toolkit.py"
              touch "$out"
            '';
      };
    };
}
