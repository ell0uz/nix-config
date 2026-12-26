{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.btop =
    {
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.btop ];

      # TODO: Integrate Stylix theme/colors (e.g., pass Stylix-generated btop theme or color_theme)
      settings = {
        vim_keys = true;
      };
    };

  flake.modules.homeManager.btop = {
    imports = [
      flakeConfig.flake.wrappers.btop.install
    ];

    wrappers.btop.enable = true;
  };
}
