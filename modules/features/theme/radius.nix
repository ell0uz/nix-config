{
  flake.modules.nixos.radius =
    { lib, ... }:
    {
      dendrix.radius = lib.mkDefault {
        window = 8;
        shellScale = 0.8;
        bar = 8;
        capsule = 8;
        dock = 8;
        overlay = 8;
      };
    };
}
