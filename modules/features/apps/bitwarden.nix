_: {
  flake.modules.homeManager.bitwarden =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.packages = with pkgs; [
        bitwarden-cli
      ];

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [
          ".config/Bitwarden CLI"
        ];
      };
    };
}
