{ inputs, ... }:
{
  flake.modules.homeManager.command-not-found =
    { osConfig, lib, ... }:
    {
      imports = [ inputs.nix-index-database.homeModules.default ];
      programs.nix-index.enable = true;

      home.persistence."/persist" =
        lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL)
          {
            directories = [ ".cache/nix-index" ];
          };
    };
}
