{ config, inputs, ... }:
let
  flakeConfig = config;
in
{
  flake.wrappers.flea =
    {
      wlib,
      lib,
      pkgs,
      ...
    }:
    let
      tomlFormat = pkgs.formats.toml { };

      # TODO:
      # Mirror system font families from modules/features/core/fonts.nix so the
      # standalone wrapper remains portable (1:1) without losing UI, CJK, or emoji fallbacks.
      fontsConf = pkgs.makeFontsConf {
        fontDirectories = with pkgs; [
          inter
          nerd-fonts.jetbrains-mono
          noto-fonts
          noto-fonts-cjk-sans
          noto-fonts-color-emoji
        ];
      };
    in
    {
      imports = [ wlib.modules.default ];

      options = {
        portalEnable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Install Flea's user-scoped XDG file chooser portal files via Home Manager.";
        };

        fileManager1Enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Install Flea's user-scoped org.freedesktop.FileManager1 D-Bus service via Home Manager.";
        };

        defaultHandlerEnable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Register Flea as the default handler for inode/directory via Home Manager.";
        };

        keys = lib.mkOption {
          inherit (tomlFormat) type;
          default = { };
          description = "Custom key bindings written to $XDG_CONFIG_HOME/flea/keys.toml by Home Manager.";
        };

        colors = lib.mkOption {
          inherit (tomlFormat) type;
          default = { };
          description = "Theme colors and transparency overrides written to $XDG_CONFIG_HOME/flea/colors.toml by Home Manager.";
        };

        appearance = lib.mkOption {
          inherit (tomlFormat) type;
          default = { };
          description = "Appearance configuration written to $XDG_CONFIG_HOME/flea/appearance.toml by Home Manager.";
        };

        extraConfigFiles = lib.mkOption {
          type = lib.types.attrsOf (lib.types.either tomlFormat.type lib.types.str);
          default = { };
          description = "Additional files written under $XDG_CONFIG_HOME/flea/<name> (TOML attrsets are serialized; strings are written verbatim).";
        };
      };

      config = {
        package = lib.mkDefault (
          inputs.flea.packages.${pkgs.stdenv.hostPlatform.system}.flea.override {
            installDesktopServices = false;
          }
        );

        colors = lib.mkDefault (
          lib.optionalAttrs (flakeConfig ? dendrix && flakeConfig.dendrix ? colors) (
            let
              c = flakeConfig.dendrix.colors;
            in
            {
              background = "#${c.base00}";
              surface = "#${c.base01}";
              foreground = "#${c.base05}";
              muted = "#${c.base04}";
              border = "#${c.base02}";
              accent = "#${c.base09}";
              selection_bg = "#${c.base02}";
              selection_fg = "#${c.base06}";
              error = "#${c.base12}";
            }
          )
        );

        appearance = lib.mkDefault {
          theme = flakeConfig.dendrix.base24Meta.polarity or "dark";
          font_family = "Inter";
          mono_font_family = "JetBrainsMono Nerd Font";
          font_size = 13;
          show_hidden = false;
        };

        env = {
          FONTCONFIG_FILE = "${fontsConf}";
        };

        # Upstream packaging/nix/package.nix already wraps ripgrep, bubblewrap,
        # util-linux, xdg-utils, wl-clipboard, diffutils, ffmpegthumbnailer,
        # libnotify, and glib.bin. Only add extra CLI utilities here.
        runtimePkgs = with pkgs; [
          bat
          jq
          p7zip
          unzip
          tarlz
          libarchive
        ];
      };
    };

  flake.modules.nixos.flea =
    { config, lib, ... }:
    lib.mkIf (!config.dendrix.isWSL) {
      # Route XDG file chooser requests to Flea (AirDrop itself is imported on
      # non-WSL hosts via inputs.flea.nixosModules.airdrop in modules/hosts.nix).
      xdg.portal = {
        enable = lib.mkDefault true;
        config.common."org.freedesktop.impl.portal.FileChooser" = lib.mkDefault [ "flea" ];
      };
    };

  flake.modules.homeManager.flea =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.wrappers.flea;
      tomlFormat = pkgs.formats.toml { };

      mkTomlFile =
        name: value:
        lib.mkIf (value != { }) {
          source = tomlFormat.generate "flea-${name}" value;
        };

      extraXdgFiles = lib.mapAttrs' (
        name: value:
        lib.nameValuePair "flea/${name}" (
          if builtins.isString value then
            { text = value; }
          else
            { source = tomlFormat.generate "flea-${lib.replaceStrings [ "/" ] [ "-" ] name}" value; }
        )
      ) cfg.extraConfigFiles;
    in
    {
      imports = [
        flakeConfig.flake.wrappers.flea.install
      ];

      config = lib.mkIf (!osConfig.dendrix.isWSL) {
        wrappers.flea = {
          enable = true;
          colors =
            let
              c = osConfig.dendrix.colors;
            in
            {
              background = "#${c.base00}";
              surface = "#${c.base01}";
              foreground = "#${c.base05}";
              muted = "#${c.base04}";
              border = "#${c.base02}";
              accent = "#${c.base09}";
              selection_bg = "#${c.base02}";
              selection_fg = "#${c.base06}";
              error = "#${c.base12}";
            };
          appearance = {
            theme = osConfig.dendrix.base24Meta.polarity or "dark";
            font_family = osConfig.dendrix.fonts.sansSerif.name;
            mono_font_family = osConfig.dendrix.fonts.monospace.name;
            font_size = 13;
            show_hidden = false;
          };
        };

        xdg = {
          configFile = {
            "flea/keys.toml" = mkTomlFile "keys.toml" cfg.keys;
            "flea/colors.toml" = mkTomlFile "colors.toml" cfg.colors;
            "flea/appearance.toml" = mkTomlFile "appearance.toml" cfg.appearance;
          }
          // extraXdgFiles;

          dataFile = {
            "xdg-desktop-portal/portals/flea.portal" = lib.mkIf cfg.portalEnable {
              source = "${cfg.package}/share/flea/services/flea.portal";
            };
            "dbus-1/services/org.freedesktop.impl.portal.desktop.flea.service" = lib.mkIf cfg.portalEnable {
              source = "${cfg.package}/share/flea/services/org.freedesktop.impl.portal.desktop.flea.service";
            };
            "dbus-1/services/com.thisisgm.flea.FileManager1.service" = lib.mkIf cfg.fileManager1Enable {
              source = "${cfg.package}/share/flea/services/com.thisisgm.flea.FileManager1.service";
            };
          };

          mimeApps = lib.mkIf cfg.defaultHandlerEnable {
            enable = lib.mkDefault true;
            defaultApplications."inode/directory" = lib.mkDefault [ "com.thisisgm.flea.desktop" ];
          };
        };

        home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
          directories = [
            ".local/share/flea"
            ".local/state/flea"
            ".config/flea/plugins"
          ];
        };
      };
    };
}
