{
  flake.modules.nixos.ly =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      services.displayManager.ly = {
        enable = true;
        settings = {
          animation = "colormix";
          type_username = false;
        };
      };
    };
}
