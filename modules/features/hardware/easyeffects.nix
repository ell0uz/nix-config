{
  flake.modules.homeManager.easyeffects =
    { lib, osConfig, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      services.easyeffects = {
        enable = true;
      };
    };
}
