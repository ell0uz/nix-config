{
  flake.modules.nixos.gvfs =
    { config, lib, ... }:
    lib.mkIf config.dendrix.hasImpermanence {
      # Trashing support
      services.gvfs.enable = true;
    };
}
