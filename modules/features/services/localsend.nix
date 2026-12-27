{
  flake.modules.nixos.localsend =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      programs.localsend = {
        enable = true;
        openFirewall = true;
      };
    };

  flake.modules.homeManager.localsend =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL && osConfig.dendrix.hasImpermanence) {
      home.persistence."/persist" = {
        directories = [ ".local/share/org.localsend.localsend_app" ];
      };
    };
}
