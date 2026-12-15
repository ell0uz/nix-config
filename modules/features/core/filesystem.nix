{
  flake.modules.nixos.filesystem =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services = {
        udisks2.enable = true;
        gvfs.enable = true;
        fstrim.enable = true;
      };
    };

  flake.modules.homeManager.filesystem =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      # Auto-mount removable drives under /run/media/$USER
      services.udiskie.enable = true;
    };
}
