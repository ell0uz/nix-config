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
            separator = " ";
            brightColor = false;
            key = {
              type = "icon"; # Shows icons only instead of text keys
            };
            percent = {
              type = [
                "num"
                "num-color"
              ];
            };
          };

          modules = [
            # --- HARDWARE BOX ---
            {
              type = "custom";
              format = "╭──────────────────────────────Hardware──────────────────────────────╮";
            }
            {
              type = "host";
              key = "PC";
              format = "{name}";
            }
            "cpu"
            "gpu"
            "display"
            {
              type = "disk";
              folders = "/";
              format = "{size-used} / {size-total} ({size-percentage}) - {filesystem}";
            }
            {
              type = "memory";
              format = "{used} / {total} ({percentage})";
            }
            "swap"
            {
              type = "custom";
              format = "╰────────────────────────────────────────────────────────────────────╯";
            }
            "break"

            # --- SOFTWARE BOX ---
            {
              type = "custom";
              format = "╭──────────────────────────────Software──────────────────────────────╮";
            }
            {
              type = "os";
              key = "OS";
              format = "{pretty-name}";
            }
            "kernel"
            "wm"
            {
              type = "terminal";
              format = "{pretty-name}";
            }

            "packages"
            {
              type = "colors";
              key = "Colors";
              symbol = "circle";
            }
            "terminalfont"
            {
              type = "custom";
              format = "╰────────────────────────────────────────────────────────────────────╯";
            }
            "break"

            # --- AGE / UPTIME / UPDATE BOX ---
            {
              type = "custom";
              format = "╭────────────────────────Age / Uptime / Update───────────────────────╮";
            }
            {
              type = "disk";
              key = "OS Age";
              keyIcon = "  ";
              folders = "/nix";
              format = "OS Age: {days} days";
            }
            {
              type = "uptime";
              format = "Uptime: {formatted}";
            }
            {
              type = "command";
              key = "Update";
              keyIcon = "  ";
              # Reads the last modification date of your NixOS system profile
              text = "date -r /nix/var/nix/profiles/system '+%A %d %B %Y at %H:%M'";
              format = "Update: {result}";
            }
            {
              type = "custom";
              format = "╰────────────────────────────────────────────────────────────────────╯";
            }
          ];
        }
        (lib.mapAttrsRecursive (_: lib.mkDefault) (renderColors config.dendrix.colors))
      ];
    };

  flake.modules.nixos.fastfetch = fastfetch;
  flake.modules.homeManager.fastfetch = fastfetch;
}
