{ inputs, ... }:
{
  imports = [
    inputs.wrappers.flakeModules.wrappers
  ];

  perSystem =
    _:
    {
      wrappers.packages = {
        nick = true;
        aorus-mux = true;
        aorus-fan = true;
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
      };
    };
}
