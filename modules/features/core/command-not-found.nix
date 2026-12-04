{ inputs, ... }:
{
  flake.modules.homeManager.command-not-found =
    { osConfig, lib, ... }:
    {
      imports = [ inputs.nix-index-database.homeModules.default ];
      programs.nix-index.enable = true;

      home.persistence."/persist" =
        lib.mkIf osConfig.dendrix.hasImpermanence
          {
            directories = [ ".cache/nix-index" ];
          };
    };
}
