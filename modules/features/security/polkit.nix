{
  flake.modules.nixos.polkit =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      security.polkit = {
        enable = true;
        enablePkexecWrapper = true;
      };
    };
}
