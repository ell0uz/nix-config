{ lib, ... }:
let
  stripNulls =
    x:
    if lib.isAttrs x && !(lib.isDerivation x) then
      let
        mapped = lib.mapAttrs (_: stripNulls) (lib.filterAttrs (_: v: v != null) x);
      in
      lib.filterAttrs (_: v: !(lib.isAttrs v && !(lib.isDerivation v) && v == { })) mapped
    else if lib.isList x then
      map stripNulls x
    else
      x;
in
{
  flake.wrappers.nick =
    {
      config,
      lib,
      pkgs,
      wlib,
      ...
    }:
    let
      tomlFormat = pkgs.formats.toml { };
      cleanedSettings = stripNulls config.settings;
      resolvedConfig =
        if config.configFile != null then
          config.configFile
        else if cleanedSettings != { } then
          tomlFormat.generate "nick.toml" cleanedSettings
        else
          null;
    in
    {
      imports = [ wlib.modules.default ];

      options = {
        configFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Path to an existing TOML config file for nick (overrides settings).";
        };

        settings = lib.mkOption {
          default = { };
          description = "Declarative TOML configuration passed to nick via --config.";
          type = lib.types.submodule {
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
        };
      };

      config = {
        package = lib.mkDefault (pkgs.callPackage ./_package.nix { });

        constructFiles.nickConfig = lib.mkIf (resolvedConfig != null) {
          relPath = "config.toml";
          content = builtins.readFile resolvedConfig;
        };

        flags."--config" = lib.mkIf (resolvedConfig != null) "${placeholder "out"}/config.toml";

        settings = {
          defaults = {
            host = lib.mkDefault "umbreon";
            flake_ref = lib.mkDefault ".";
            require_confirm = lib.mkDefault true;
          };

          theme = {
            preset = lib.mkDefault "auto";
          };

          guides = {
            operations = lib.mkDefault "docs/operations.md";
            recovery = lib.mkDefault "docs/operations.md";
            install = lib.mkDefault "docs/install.md";
            secrets = lib.mkDefault "docs/secrets.md";
            architecture = lib.mkDefault "docs/architecture.md";
            module-example = lib.mkDefault "docs/module-example.md";
            wrappers = lib.mkDefault "docs/wrappers.md";
          };
        };
      };
    };
}
