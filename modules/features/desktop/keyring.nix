{
  flake.modules.nixos.keyring =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.oo7.enable = true;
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
