{
  flake.modules.homeManager.vesktop =
    { lib, osConfig, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.vesktop.enable = true;
    };
}
