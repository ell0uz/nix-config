{ inputs, ... }: {
  flake.modules.homeManager.ayugram =
    { lib, osConfig, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = [
        inputs.ayugram-desktop.packages.${osConfig.dendrix.system}.ayugram-desktop
      ];
      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".local/share/AyuGramDesktop" ];
      };
    };
}
