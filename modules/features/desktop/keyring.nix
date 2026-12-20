{
  flake.modules.nixos.keyring =
    { config, lib, ... }:
    let
      sddmEnabled = config.services.displayManager.sddm.enable;
    in
    lib.mkIf (!config.dendrix.isWSL) {
      services.oo7.enable = true;
      security.pam.services.login.oo7.enable = true;
      security.pam.services.sddm.oo7.enable = lib.mkIf sddmEnabled true;
      # security.pam.services."sddm-autologin".oo7.enable = lib.mkIf sddmEnabled true;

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
