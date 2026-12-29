{ config, lib, ... }:
let
  flakeConfig = config;

  hexToAnsi =
    hex:
    let
      h = lib.toUpper (lib.removePrefix "#" hex);
      r = toString (lib.fromHexString (lib.substring 0 2 h));
      g = toString (lib.fromHexString (lib.substring 2 2 h));
      b = toString (lib.fromHexString (lib.substring 4 2 h));
    in
    "38;2;${r};${g};${b}";

  mkThemeSettings =
    {
      colors,
      wrap ? lib.id,
    }:
    let
      # Fastfetch expects ANSI SGR sequences ("38;2;R;G;B"), not "#RRGGBB".
      h = name: wrap (hexToAnsi colors.${name});
      c = name: hexToAnsi colors.${name};
      thresholds = {
        green = h "base0B";
        yellow = h "base0A";
        red = h "base08";
      };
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
        bar.color = {
          elapsed = h "base0D"; # single cohesive accent; percentage numbers still show thresholds
          total = h "base03";
        };
        percent.color = thresholds;
        temp.color = thresholds;
      };

      modules = wrap [
        {
          type = "title";
          color = {
            user = c "base0E";
            at = c "base03";
            host = c "base0D";
          };
        }
        {
          type = "separator";
          string = "─";
          outputColor = c "base03";
        }
        "os"
        "host"
        "kernel"
        "uptime"
        {
          type = "disk";
          key = "OS Age";
          keyIcon = "";
          folders = "/nix";
          format = "{days} days";
        }
        "packages"
        "shell"
        "de"
        "wm"
        {
          type = "terminal";
          format = "{pretty-name}";
        }
        "terminalfont"
        {
          type = "display";
          compactType = "original-with-refresh-rate";
        }
        {
          type = "cpu";
          temp = true;
        }
        {
          type = "gpu";
          temp = true;
        }
        "memory"
        "swap"
        {
          type = "disk";
          folders = "/";
        }
        {
          type = "battery";
          key = "Battery";
        }
        "break"
        {
          type = "colors";
          symbol = "circle";
        }
      ];
    };

  fastfetchModule =
    {
      config,
      lib,
      ...
    }@args:
    let
      osCfg = args.osConfig or null;
      osDendrix = if osCfg != null then (osCfg.dendrix or { }) else { };
      localDendrix = config.dendrix or { };

      isWSL = (osDendrix.isWSL or false) || (localDendrix.isWSL or false);
      colors =
        if (localDendrix.colors or null) != null then
          localDendrix.colors
        else if (osDendrix.colors or null) != null then
          osDendrix.colors
        else
          flakeConfig.dendrix.colors;
    in
    {
      imports = [
        flakeConfig.flake.wrappers.fastfetch.install
      ];

      config = lib.mkIf (!isWSL) {
        wrappers.fastfetch = {
          enable = lib.mkDefault true;
          settings = mkThemeSettings { inherit colors; };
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
            separator = "";
            brightColor = false;
            key = {
              type = "both";
              width = 19;
            };
            size = {
              binaryPrefix = "iec";
              ndigits = 1;
            };
            temp = {
              unit = "C";
              ndigits = 0;
            };
            bar = {
              width = 10;
              char = {
                elapsed = "■";
                total = "─";
              };
              border = {
                left = "";
                right = "";
              };
            };
            percent = {
              type = [
                "num"
                "bar"
                "num-color"
              ];
              ndigits = 0;
            };
          };
        }
        (lib.optionalAttrs (flakeConfig ? dendrix && flakeConfig.dendrix ? colors) (mkThemeSettings {
          colors = flakeConfig.dendrix.colors;
          wrap = lib.mkDefault;
        }))
      ];
    };

  flake.modules.nixos.fastfetch = fastfetchModule;
  flake.modules.homeManager.fastfetch = fastfetchModule;
}
