{ inputs, lib, ... }:
{
  imports = [
    inputs.wrappers.flakeModules.wrappers
  ];

  perSystem =
    { system, ... }:
    {
      wrappers.packages = {
        # Raw packages are exported by modules/packages/<name>/default.nix
        nick = true;
        aorus-mux = true;
        aorus-fan = true;
      }
      // lib.optionalAttrs (!(lib.hasSuffix "-linux" system)) {
        noctalia = true;
        umbriel = true;
        wlr-which-key = true;
        kitty = true;
        foot = true;
        nh = true;
        btop = true;
        jujutsu = true;
        flea = true;
        cliamp = true;
        eza = true;
        tealdeer = true;
        fastfetch = true;
        cava = true;
        spotify = true;
      };
    };
}
