{ config, ... }:
let
  flakeConfig = config;
  eza = {
    imports = [
      flakeConfig.flake.wrappers.eza.install
    ];

    wrappers.eza.enable = true;
  };
in
{
  flake.wrappers.eza =
    { wlib, ... }:
    {
      imports = [ wlib.wrapperModules.eza ];

      # TODO: Integrate Stylix theme/colors for eza
      theme = { };
    };

  flake.modules.nixos.eza = eza;
  flake.modules.homeManager.eza = eza;
}
