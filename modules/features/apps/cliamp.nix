{ config, inputs, ... }:
let
  flakeConfig = config;
  stripNulls =
    lib: x:
    if lib.isAttrs x && !(lib.isDerivation x) then
      let
        mapped = lib.mapAttrs (_: stripNulls lib) (lib.filterAttrs (_: v: v != null) x);
      in
      lib.filterAttrs (_: v: !(lib.isAttrs v && !(lib.isDerivation v) && v == { })) mapped
    else if lib.isList x then
      map (stripNulls lib) x
    else
      x;
in
{
  flake.wrappers.cliamp =
    {
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      tomlFormat = pkgs.formats.toml { };
    in
    {
      imports = [ wlib.modules.default ];

      options = {
        configFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Path to an existing TOML config file written to $XDG_CONFIG_HOME/cliamp/config.toml (overrides settings).";
        };

        settings = lib.mkOption {
          default = { };
          description = "Typed declarative TOML configuration (with freeform fallback) written to $XDG_CONFIG_HOME/cliamp/config.toml.";
          type = lib.types.submodule {
            freeformType = tomlFormat.type;
            options = {
              visualizer = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Visualizer mode name (e.g. YinYang, Bars, Wave, Scope, Heartbeat).";
              };

              theme = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Theme name (empty string uses default theme).";
              };

              provider = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Default music provider (e.g. cliamp, podcast).";
              };

              initial_directory = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Initial local music directory path.";
              };

              downloads = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    directory = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "Downloads directory path (empty string leaves unset).";
                    };
                  };
                };
              };

              podcast = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    country = lib.mkOption {
                      type = lib.types.nullOr (lib.types.strMatching "^[a-z]{2}$");
                      default = null;
                      description = "Two-letter lowercase ISO country code for podcast charts (e.g. uz, us).";
                    };
                  };
                };
              };
            };
          };
        };
      };

      config = {
        package = lib.mkDefault inputs.cliamp.packages.${pkgs.stdenv.hostPlatform.system}.default;
      };
    };

  flake.modules.homeManager.cliamp =
    {
      config,
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.wrappers.cliamp;
      tomlFormat = pkgs.formats.toml { };
      cleanedSettings = stripNulls lib cfg.settings;
      resolvedConfig =
        if cfg.configFile != null then
          cfg.configFile
        else if cleanedSettings != { } then
          tomlFormat.generate "cliamp-config.toml" cleanedSettings
        else
          null;
    in
    {
      imports = [
        flakeConfig.flake.wrappers.cliamp.install
      ];

      wrappers.cliamp = {
        enable = true;
        settings = {
          visualizer = lib.mkDefault "YinYang";
          theme = lib.mkDefault "";
          provider = lib.mkDefault "cliamp";
          initial_directory = lib.mkDefault "~/Music";

          downloads = {
            directory = lib.mkDefault "";
          };

          podcast = {
            country = lib.mkDefault "uz";
          };
        };
      };

      # Write config.toml via Home Manager instead of pointing CLIAMP_CONFIG_DIR
      # at a read-only store path, since cliamp writes history.toml, cliamp.log,
      # bookmarks_migrated, and *.lock files in the same directory.
      xdg.configFile."cliamp/config.toml" = lib.mkIf (resolvedConfig != null) {
        source = resolvedConfig;
      };

      home.persistence."/persist" = lib.mkIf osConfig.dendrix.hasImpermanence {
        directories = [ ".config/cliamp" ];
      };
    };
}
