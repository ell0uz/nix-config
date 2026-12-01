{
  flake.modules.nixos.plasma6 =
    { lib, config, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services = {
        desktopManager.plasma6.enable = true;
        displayManager.plasma-login-manager.enable = lib.mkDefault false;
      };
    };
}
