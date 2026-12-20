{
  flake.modules.nixos.keyring =
    { config, lib, ... }:
    let
      sddmEnabled = config.services.displayManager.sddm.enable;
    in
    lib.mkIf (!config.dendrix.isWSL) {
      services.oo7.enable = true;

      # PAM unlocks oo7 on interactive password logins; autologin bypasses
      # password capture and relies on oo7.keyring-encryption-password instead.
      security.pam.services.login.oo7.enable = true;
      security.pam.services.sddm.oo7.enable = lib.mkIf sddmEnabled true;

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
          # Stores encrypted oo7.keyring-encryption-password for autologin unlock.
          {
            directory = ".config/credstore.encrypted";
            mode = "0700";
          }
        ];
      };
    };
}
