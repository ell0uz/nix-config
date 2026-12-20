{
  flake.modules.nixos.keyring =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.oo7.enable = true;
      security.pam.services."sddm-autologin".oo7.enable =
        lib.mkIf config.services.displayManager.sddm true;

      programs.seahorse.enable = true;
    };
  flake.modules.homeManager.keyring =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      home.persistence."/persist" = {
        directories = [
          {
            directory = ".local/share/keyrings";
            mode = "0700";
          }
        ];
      };
    };
}
