{
  config,
  inputs,
  lib,
  ...
}:
let
  flakeConfig = config;
  b24 = import ../../../_lib/dendrix-base24.nix { inherit lib; };

  mkPaletteVariant =
    c:
    let
      ink =
        bg:
        "#${
          b24.bestInk bg [
            c.base00
            c.base07
          ]
        }";
    in
    {
      primary = "#${c.base0B}";
      on_primary = ink c.base0B;
      secondary = "#${c.base09}";
      on_secondary = ink c.base09;
      tertiary = "#${c.base0C}";
      on_tertiary = ink c.base0C;
      error = "#${c.base08}";
      on_error = ink c.base08;
      surface = "#${c.base00}";
      on_surface = "#${c.base05}";
      surface_container = "#${c.base10}";
      on_surface_variant = "#${c.base04}";
      outline_variant = "#${c.base02}";
      hover = "#${c.base01}";
      on_hover = "#${c.base06}";

      terminal = {
        background = "#${c.base00}";
        foreground = "#${c.base05}";
        cursor = "#${c.base0B}";
        cursor_text = "#${c.base00}";
        selection_bg = "#${c.base02}";
        selection_fg = "#${c.base06}";

        normal = {
          black = "#${c.base00}";
          red = "#${c.base08}";
          green = "#${c.base0B}";
          yellow = "#${c.base0A}";
          blue = "#${c.base0D}";
          magenta = "#${c.base0E}";
          cyan = "#${c.base0C}";
          white = "#${c.base05}";
        };

        bright = {
          black = "#${c.base03}";
          red = "#${c.base12}";
          green = "#${c.base14}";
          yellow = "#${c.base13}";
          blue = "#${c.base16}";
          magenta = "#${c.base17}";
          cyan = "#${c.base15}";
          white = "#${c.base07}";
        };
      };
    };

  mkDendrixPaletteJson =
    {
      schemes,
      override ? { },
    }:
    let
      darkPalette =
        (b24.resolve {
          scheme = schemes.dark;
          inherit override;
        }).palette;
      lightPalette =
        (b24.resolve {
          scheme = schemes.light;
          inherit override;
        }).palette;
    in
    builtins.toJSON {
      version = 2;
      dark = mkPaletteVariant darkPalette;
      light = mkPaletteVariant lightPalette;
    };
in
{
  flake.wrappers.noctalia =
    {
      config,
      wlib,
      pkgs,
      ...
    }:
    {
      imports = [ wlib.wrapperModules.noctalia ];

      # Keep the wrapper's generated config directory as Noctalia's config root.
      env.NOCTALIA_CONFIG_DIR = "${config.configPlaceholder}/";

      settings.theme = {
        source = "custom";
        custom_palette = "Dendrix";
      };

      settings.plugins = {
        source = [
          {
            name = "official";
            kind = "path";
            location = "${inputs.noctalia-plugins}";
            enabled = true;
          }
          {
            name = "community";
            kind = "path";
            location = "${inputs.noctalia-community-plugins}";
            enabled = true;
          }
        ];
      };

      # Generate the v5 palette where Noctalia will look for it:
      # $NOCTALIA_CONFIG_DIR/palettes/Dendrix.json
      constructFiles.dendrixPalette = {
        output = config.configDrvOutput;
        relPath = "${config.generatedConfigDirname}/palettes/Dendrix.json";
        content = lib.mkDefault (mkDendrixPaletteJson {
          inherit (flakeConfig.dendrix) schemes override;
        });
      };

      runtimePkgs = with pkgs; [
        mpv
        mpvpaper
        grim
        slurp
        tesseract
        procps
        pulseaudio
        udiskie
        xdg-utils
      ];
    };

  flake.modules.nixos.noctalia = { lib, ... }: {
    networking.networkmanager.enable = lib.mkDefault true;
    hardware.bluetooth.enable = lib.mkDefault true;
    services.power-profiles-daemon.enable = lib.mkDefault true;
    services.upower.enable = lib.mkDefault true;
  };

  flake.modules.homeManager.noctalia =
    { osConfig, lib, ... }:
    {
      imports = [ flakeConfig.flake.wrappers.noctalia.install ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.noctalia = {
          enable = true;
          settings.theme.mode = osConfig.dendrix.base24Meta.polarity or "dark";
          constructFiles.dendrixPalette.content = mkDendrixPaletteJson {
            inherit (osConfig.dendrix) schemes override;
          };
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".cache/noctalia"
            ".local/state/noctalia"
          ];
        };
      };
    };
}
