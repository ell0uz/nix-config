{
  flake.modules.homeManager.obsidian =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [ pkgs.obsidian ];

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".config/obsidian" ];
      };
    };
}
