# Satty screenshot annotation aspect
{ config, lib, ... }:
let
  flakeConfig = config;
  renderPalette =
    c:
    map (n: "#${c.${n}}") [
      "base08"
      "base09"
      "base0A"
      "base0B"
      "base0C"
      "base0D"
      "base0E"
      "base05"
    ];
in
{
  flake.wrappers.satty =
    {
      pkgs,
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.satty ];

      runtimePkgs = [ pkgs.wl-clipboard-rs ];

      settings = {
        general = {
          fullscreen = false;
          early-exit = false;
          initial-tool = "brush";
          copy-command = "wl-copy";
          actions-on-enter = [ "save-to-clipboard" ];
          annotation-size-factor = 1.5;
          output-filename = "/home/${flakeConfig.identity.userName}/Pictures/Screenshots/satty-%Y-%m-%d_%H-%M-%S.png";
          save-after-copy = false;
          default-hide-toolbars = false;
        };

        color-palette = {
          palette = lib.mkDefault (renderPalette flakeConfig.dendrix.colors);
        };
      };
    };

  flake.modules.homeManager.satty =
    { lib, osConfig, ... }:
    {
      imports = [ flakeConfig.flake.wrappers.satty.install ];

      wrappers.satty = lib.mkIf (!osConfig.dendrix.isWSL) {
        enable = true;
        settings.color-palette.palette = renderPalette osConfig.dendrix.colors;
      };
    };
}
