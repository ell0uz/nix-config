{
  flake.modules.nixos.filesystem =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services = {
        udisks2.enable = true;
        gvfs.enable = true;
        fstrim.enable = true;
      };
      systemd.tmpfiles.rules = lib.mkIf (config.dendrix.hostname == "umbreon") [
        "d /data 0755 ${config.dendrix.userName} users -"
      ];
    };

  flake.modules.homeManager.filesystem =
    { osConfig, lib, ... }:
    lib.mkIf (!osConfig.dendrix.isWSL) {
      # Auto-mount removable drives under /run/media/$USER
      services.udiskie.enable = true;
    };
}
