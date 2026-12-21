{
  flake.modules.nixos.gvfs = {
    # Trashing support
    services.gvfs.enable = true;
  };
}
