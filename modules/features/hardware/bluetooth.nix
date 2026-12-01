# Bluetooth TUI
{
  flake.modules.nixos.bluetooth =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = false;
      };

      environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
        directories = [ "/var/lib/bluetooth" ];
      };
    };

  flake.modules.homeManager.bluetuith =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      programs.bluetuith.enable = true;
    };
}
