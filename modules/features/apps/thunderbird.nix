{
  flake.modules.homeManager.thunderbird =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.thunderbird = {
        enable = true;
        profiles.default.isDefault = true;
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".thunderbird"
        ];
      };
    };
}
