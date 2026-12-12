{
  flake.modules.homeManager.vesktop =
    { lib, osConfig, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.vesktop.enable = true;

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".config/vesktop" ];
      };
    };
}
