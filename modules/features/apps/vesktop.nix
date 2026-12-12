{
  flake.modules.homeManager.vesktop =
    { lib, config, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.vesktop.enable = true;
    };
}
