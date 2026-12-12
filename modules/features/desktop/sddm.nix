{
  flake.modules.nixos.sddm =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.displayManager.sddm = {
        enable = true;
        wayland.enable = true;
      };
      services.displayManager.autoLogin = {
        enable = true;
        user = config.dendrix.userName;
      };
    };
}
