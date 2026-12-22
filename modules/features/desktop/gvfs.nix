{
  flake.modules.nixos.gvfs =
    { config, lib, ... }:
    lib.mkIf config.dendrix.isWSL {
      # Trashing support
      services.gvfs.enable = true;
    };
}
