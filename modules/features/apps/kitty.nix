{ self, ... }:
{
  flake.wrappers.kitty =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.kitty ];
    };

  flake.modules.homeManager.kitty =
    {
      pkgs,
      osConfig,
      lib,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.kitty
      ];
    };
}
