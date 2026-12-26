{
  flake.modules.nixos.opacity =
    { lib, ... }:
    {
      dendrix.opacity = lib.mkDefault {
        applications = 0.95;
        terminal = 0.82;
        desktop = 1.0;
        popups = 0.95;
      };
    };
}
