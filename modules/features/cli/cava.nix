{ config, lib, ... }:
let
  flakeConfig = config;

  renderColors =
    c:
    let
      h = n: "'#${c.${n}}'";
    in
    {
      color = {
        foreground = h "base0D";
        gradient = 1;
        gradient_count = 6;
        gradient_color_1 = h "base0D"; # Blue
        gradient_color_2 = h "base0C"; # Cyan
        gradient_color_3 = h "base0B"; # Green
        gradient_color_4 = h "base0A"; # Yellow
        gradient_color_5 = h "base09"; # Orange
        gradient_color_6 = h "base08"; # Red
      };
    };

  cava =
    {
      config,
      lib,
      ...
    }@args:
    let
      sysConfig = args.osConfig or config;
    in
    {
      imports = [
        flakeConfig.flake.wrappers.cava.install
      ];

      config = lib.mkIf (!(sysConfig.dendrix.isWSL or false)) {
        wrappers.cava = {
          enable = true;
          settings = renderColors sysConfig.dendrix.colors;
        };
      };
    };
in
{
  flake.wrappers.cava =
    {
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.cava ];

      settings = lib.mkMerge [
        {
          general = {
            framerate = 60;
            bars = 0;
            bar_width = 2;
            bar_spacing = 1;
          };

          input = {
            method = "pipewire";
            source = "auto";
          };

          output = {
            method = "noncurses";
            orientation = "horizontal"; # Bars grow up & down from the center
            channels = "stereo";
          };

          smoothing = {
            monstercat = 0; # Disable monstercat wave for sharper individual peaks
            waves = 0;
            noise_reduction = 65; # Lower = snappier, faster reaction
          };
        }
        # Applies mkDefault to each leaf value so [color] is never dropped!
        (lib.mapAttrsRecursive (_: lib.mkDefault) (renderColors config.dendrix.colors))
      ];
    };

  flake.modules.nixos.cava = cava;
  flake.modules.homeManager.cava = cava;
}
