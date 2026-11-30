{
  flake.modules.nixos.ly =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      enable = true;
      settings = {
        animation = "colormix";
        type_username = false;
      };
    };
}
