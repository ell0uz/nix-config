{ lib, ... }:
let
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

  mkNickOptions =
    {
      lib,
      pkgs,
      tomlFormat,
      configDesc,
    }:
    let
      settingsType = lib.types.submodule {
        freeformType = tomlFormat.type;
        options = {
          theme = lib.mkOption {
            default = { };
            type = lib.types.submodule {
              freeformType = tomlFormat.type;
              options = {
                preset = lib.mkOption {
                  type = lib.types.nullOr (
                    lib.types.enum [
                      "auto"
                      "grayscale"
                      "catppuccin"
                    ]
                  );
                  default = null;
                  description = "TUI theme preset.";
                };
              };
            };
          };

          defaults = lib.mkOption {
            default = { };
            type = lib.types.submodule {
              freeformType = tomlFormat.type;
              options = {
                host = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Default target NixOS host.";
                };
                flake_ref = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Default flake reference passed to {flake} command templates.";
                };
                require_confirm = lib.mkOption {
                  type = lib.types.nullOr lib.types.bool;
                  default = null;
                  description = "Require confirmation before running mutating commands.";
                };
                repo_root = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Repository root path so nick works from any working directory (supports ~/).";
                };
                editor = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Editor launched by `e` / `nick edit` (defaults to $VISUAL/$EDITOR).";
                };
                pager = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Markdown guide reader (defaults to leaf, glow, bat).";
                };
              };
            };
          };

          guides = lib.mkOption {
            type = lib.types.nullOr (lib.types.attrsOf lib.types.str);
            default = null;
            description = "Map of guide topic names to Markdown file paths relative to repo_root.";
          };

          commands = lib.mkOption {
            type = lib.types.nullOr (
              lib.types.listOf (
                lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    id = lib.mkOption {
                      type = lib.types.str;
                      description = "Command identifier (reusing a built-in id overrides it).";
                    };
                    group = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "Group label displayed in the Ops view.";
                    };
                    label = lib.mkOption {
                      type = lib.types.str;
                      description = "Human-readable command label.";
                    };
                    cmd = lib.mkOption {
                      type = lib.types.str;
                      description = "Shell command template (supports {flake} and {host}).";
                    };
                    mutating = lib.mkOption {
                      type = lib.types.nullOr lib.types.bool;
                      default = null;
                      description = "Whether executing this command requires confirmation.";
                    };
                    description = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "Optional longer description.";
                    };
                  };
                }
              )
            );
            default = null;
            description = "Custom or overridden command entries.";
          };
        };
      };
    in
    {
      enable = lib.mkEnableOption "nick interactive flake operator console";

      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.callPackage ./_package.nix { };
        description = "The nick package to install.";
      };

      configFile = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        description = "Path to an existing TOML config file for nick (overrides settings).";
      };

      settings = lib.mkOption {
        type = settingsType;
        default = { };
        description = configDesc;
      };
    };

  resolveNickConfig =
    { cfg, tomlFormat }:
    let
      cleaned = stripNulls lib cfg.settings;
    in
    if cfg.configFile != null then
      cfg.configFile
    else if cleaned != { } then
      tomlFormat.generate "nick.toml" cleaned
    else
      null;
in
{
  # 1. Flake Overlay: Exposes `pkgs.nick`
  flake.overlays.nick = _final: prev: {
    nick = prev.callPackage ./_package.nix { };
  };

  # 2. Optional NixOS Module: Wraps `nick` with `--config` when declarative config is set
  flake.nixosModules.nick =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.programs.nick;
      tomlFormat = pkgs.formats.toml { };
      resolvedConfig = resolveNickConfig { inherit cfg tomlFormat; };
      finalPackage =
        if resolvedConfig != null then
          pkgs.symlinkJoin {
            name = "nick-wrapped";
            paths = [ cfg.package ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/nick \
                --add-flags "--config" \
                --add-flags "${resolvedConfig}"
            '';
          }
        else
          cfg.package;
    in
    {
      options.programs.nick = mkNickOptions {
        inherit lib pkgs tomlFormat;
        configDesc = "Declarative TOML configuration passed to nick via --config.";
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ finalPackage ];
      };
    };

  # 3. Optional Home Manager Module: Writes ~/.config/nick/config.toml
  flake.homeManagerModules.nick =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.programs.nick;
      tomlFormat = pkgs.formats.toml { };
      resolvedConfig = resolveNickConfig { inherit cfg tomlFormat; };
    in
    {
      options.programs.nick = mkNickOptions {
        inherit lib pkgs tomlFormat;
        configDesc = "Declarative TOML configuration written to ~/.config/nick/config.toml.";
      };

      config = lib.mkIf cfg.enable {
        home.packages = [ cfg.package ];
        xdg.configFile."nick/config.toml" = lib.mkIf (resolvedConfig != null) {
          source = resolvedConfig;
        };
      };
    };

  # 4. PerSystem Package & Check
  perSystem =
    { pkgs, ... }:
    let
      package = pkgs.callPackage ./_package.nix { };
    in
    {
      packages.nick = package;
      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        nick =
          pkgs.runCommand "nick-check"
            {
              nativeBuildInputs = [ package ];
            }
            ''
              nick --help >/dev/null
              nick doctor >/dev/null
              touch "$out"
            '';
      };
    };
}
