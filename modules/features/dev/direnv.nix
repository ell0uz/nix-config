{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.direnv =
    {
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.direnv ];

      silent = true;
      nix-direnv.enable = true;

      # Optional: any direnv.toml settings from the manual
      # extraConfig = {
      #   global = {
      #     strict_env = true;
      #     load_dotenv = true;
      #   };
      # };
    };

  flake.modules.homeManager.direnv =
    { osConfig, lib, ... }:
    {
      imports = [
        flakeConfig.flake.wrappers.direnv.install
      ];

      wrappers.direnv.enable = true;

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".local/share/direnv"
        ];
      };
    };
}
