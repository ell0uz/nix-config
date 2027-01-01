{
  flake.modules.nixos.radius =
    { lib, ... }:
    {
      dendrix.radius = lib.mkDefault {
        window = 4;
        shape = "smooth";
        shellScale = 0.4;
        bar = 4;
        capsule = 4;
        dock = 4;
        overlay = 4;
      };
    };
}
