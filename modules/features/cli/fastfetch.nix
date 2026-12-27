{ config, lib, ... }:
let
  flakeConfig = config;

  renderColors =
    c:
    let
      h = n: "#${c.${n}}";
    in
    {
      logo.color = {
        "1" = h "base0D"; # blue
        "2" = h "base0C"; # cyan
        "3" = h "base0E"; # purple
        "4" = h "base0B"; # green
        "5" = h "base0A"; # yellow
        "6" = h "base09"; # orange
        "7" = h "base08"; # red
        "8" = h "base05"; # foreground
        "9" = h "base03"; # muted
      };
      display = {
        color = {
          keys = h "base0D"; # blue
          title = h "base0E"; # purple/magenta
          output = h "base05"; # foreground
          separator = h "base03"; # muted/comment
        };
        percent.color = {
          green = h "base0B"; # green
          yellow = h "base0A"; # yellow
          red = h "base08"; # red
        };
      };
    };

  fastfetch =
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
        flakeConfig.flake.wrappers.fastfetch.install
      ];

      config = lib.mkIf (!(sysConfig.dendrix.isWSL or false)) {
        wrappers.fastfetch = {
          enable = true;
          settings = renderColors sysConfig.dendrix.colors;
        };
      };
    };
in
{
  flake.wrappers.fastfetch =
    {
      wlib,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.fastfetch ];

      settings = lib.mkMerge [
        {
          "$schema" = "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json";

          logo = {
            type = "auto";
            padding = {
              top = 1;
              right = 3;
            };
          };

          display = {
            separator = "  ";
            brightColor = false;
            key = {
              type = "both";
              width = 20;
            };
            bar = {
              width = 10;
              char = {
                elapsed = "■";
                total = "─";
              };
            };
            percent = {
              type = [
                "num"
                "num-color"
              ];
            };
          };

          modules = [
            "title"
            {
              type = "separator";
              string = "─";
            }
            "os"
            "host"
            "kernel"
            "uptime"
            {
              type = "disk";
              key = "OS Age";
              keyIcon = "";
              folders = "/nix"; # More reliable on NixOS setups with ephemeral root
              format = "{days} days";
            }
            "packages"
            "shell"
            "wm"
            "terminal"
            "terminalfont"
            "cpu"
            "gpu"
            {
              type = "memory";
              format = "{used} / {total} ({percentage})";
            }
            {
              type = "disk";
              folders = "/";
            }
            "break"
            {
              type = "colors";
              symbol = "circle";
            }
          ];
        }
        (lib.mapAttrsRecursive (_: lib.mkDefault) (renderColors config.dendrix.colors))
      ];
    };

  flake.modules.nixos.fastfetch = fastfetch;
  flake.modules.homeManager.fastfetch = fastfetch;
}
