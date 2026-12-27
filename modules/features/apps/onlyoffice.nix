{
  flake.modules.homeManager.onlyoffice =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [ pkgs.onlyoffice-desktopeditors ];

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".config/onlyoffice"
          ".local/share/onlyoffice"
        ];
      };
    };
}
