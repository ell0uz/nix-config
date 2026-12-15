{ inputs, self, ... }:
{
  flake.wrappers.noctalia =
    { pkgs, wlib, ... }:
    {
      imports = [ wlib.wrapperModules.noctalia ];

      package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
      settings = {
        theme = {
          mode = "dark";
        };
      };
    };

  flake.modules.homeManager.noctalia =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.noctalia
      ];

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".local/state/noctalia"
          ".cache/noctalia"
        ];
      };
    };
}
