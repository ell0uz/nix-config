{ config, inputs, ... }:

let
  flakeConfig = config;
  c = flakeConfig.dendrix.colors;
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
        content = builtins.toJSON {
          version = 2;

          dark = {
            primary = "#${c.base0D}";
            on_primary = "#${c.base00}";
            secondary = "#${c.base0E}";
            on_secondary = "#${c.base00}";
            tertiary = "#${c.base0C}";
            on_tertiary = "#${c.base00}";
            error = "#${c.base08}";
            on_error = "#${c.base00}";
            surface = "#${c.base00}";
            on_surface = "#${c.base05}";
            surface_container = "#${c.base01}";
            on_surface_variant = "#${c.base03}";
            outline_variant = "#${c.base03}";
            hover = "#${c.base02}";
            on_hover = "#${c.base05}";

            terminal = {
              background = "#${c.base00}";
              foreground = "#${c.base05}";
              cursor = "#${c.base05}";
              cursor_text = "#${c.base00}";
              selection_bg = "#${c.base03}";
              selection_fg = "#${c.base05}";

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
                red = "#${c.base08}";
                green = "#${c.base0B}";
                yellow = "#${c.base0A}";
                blue = "#${c.base0D}";
                magenta = "#${c.base0E}";
                cyan = "#${c.base0C}";
                white = "#${c.base07}";
              };
            };
          };
        };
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
        wrappers.noctalia.enable = true;

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".cache/noctalia"
            ".local/state/noctalia/clipboard"
            ".local/state/noctalia/community-palettes"
            ".local/state/noctalia/mpvpaper"
            ".local/state/noctalia/plugins"
          ];
          files = [
            ".local/state/noctalia/notification_history.enc"
            ".local/state/noctalia/recently_used.json"
            ".local/state/noctalia/screen_time.json"
            ".local/state/noctalia/state.toml"
            ".local/state/noctalia/usage_counts.json"
          ];
        };
      };
    };
}
