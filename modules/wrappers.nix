{ inputs, lib, ... }:
{
  imports = [
    inputs.wrappers.flakeModules.wrappers
  ];

  perSystem =
    { system, ... }:
    lib.mkIf (!(lib.hasSuffix "-linux" system)) {
      wrappers.packages = {
        noctalia = true;
        umbriel = true;
        wlr-which-key = true;
        kitty = true;
        foot = true;
        nh = true;
        btop = true;
        jujutsu = true;
        flea = true;
      };
    };
}
