{ lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      package = pkgs.callPackage ./_package.nix { };
    in
    {
      packages.nick = package;
      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        nick =
          pkgs.runCommand "nick-check"
            {
              nativeBuildInputs = [ package ];
            }
            ''
              nick --help >/dev/null
              nick doctor >/dev/null
              touch "$out"
            '';
      };
    };
}
