{
  flake.modules.nixos.niri =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    lib.mkIf (!config.dendrix.isWSL) {
      niri-flake.cache.enable = false; # CI already should cover that
      programs.niri = {
        enable = true;
        package = pkgs.niri-stable;
      };
    };

  flake.modules.homeManager.niri =
    { osConfig, lib, ... }:
    lib.mkIf (osConfig.dendrix.hasImpermanence && !osConfig.dendrix.isWSL) {
      home.persistence."/persist" = {
        directories = [ ".config/niri" ];
      };
    };
}
