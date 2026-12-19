{
  flake.modules.nixos.keyring =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      # SDDM autologin has no password to unlock with, so the default keyring is
      # created with an empty password (protected at rest by LUKS)
      services.oo7.enable = true;
      security.pam.services.login.oo7.enable = true;
      programs.seahorse.enable = true;
    };
  flake.modules.homeManager.keyring = {config, lib, ...}: lib.mkIf (!config.dendrix.isWSL) {
    home.persistance."/persist" = {
      directories = [
          {
            directory = ".local/share/keyrings";
            mode = "0700";
          }
      ];
    };
  }
}
