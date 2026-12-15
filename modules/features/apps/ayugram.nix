{
  flake.modules.homeManager.ayugram =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [
        pkgs.ayugram-desktop
      ];
      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".local/share/AyuGramDesktop" ];
      };
    };
}
