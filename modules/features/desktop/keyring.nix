{
  flake.modules.nixos.keyring =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      # SDDM autologin has no password to unlock with, so the default keyring is
      # created with an empty password (protected at rest by LUKS)
      services.gnome.gnome-keyring.enable = true;
      programs.seahorse.enable = true;
    };
}
