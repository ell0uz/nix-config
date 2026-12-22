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
  flake.wrappers.aorus-mux =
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
          tomlFormat.generate "aorus-mux.toml" cleanedSettings
        else
          null;
    in
    {
      imports = [ wlib.modules.default ];

      options = {
        configFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Path to an existing TOML config file for aorus-mux (overrides settings).";
        };

        settings = lib.mkOption {
          default = { };
          description = "Typed declarative TOML configuration (with freeform fallback) passed to aorus-mux via --config.";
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

              mux = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    reboot_policy = lib.mkOption {
                      type = lib.types.nullOr (
                        lib.types.enum [
                          "prompt"
                          "auto"
                          "never"
                        ]
                      );
                      default = null;
                      description = "Behavior after switching the CMOS GPU MUX mode.";
                    };
                    confirm_switch = lib.mkOption {
                      type = lib.types.nullOr lib.types.bool;
                      default = null;
                      description = "Require interactive confirmation before switching modes.";
                    };
                    acpi_call_path = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "Path to the acpi_call proc node.";
                    };
                    read_cmd = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "ACPI method call used to read current CMOS MUX mode.";
                    };
                    write_prefix = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "ACPI method call prefix used to write CMOS MUX mode.";
                    };
                  };
                };
              };

              labels = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    intel = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "Display label for Intel MSHybrid mode.";
                    };
                    nvidia = lib.mkOption {
                      type = lib.types.nullOr lib.types.str;
                      default = null;
                      description = "Display label for NVIDIA dGPU-only mode.";
                    };
                  };
                };
              };
            };
          };
        };
      };

      config = {
        package = lib.mkDefault (pkgs.callPackage ./_package.nix { });

        constructFiles.aorusMuxConfig = lib.mkIf (resolvedConfig != null) {
          relPath = "config.toml";
          content = builtins.readFile resolvedConfig;
        };

        flags."--config" = lib.mkIf (resolvedConfig != null) "${placeholder "out"}/config.toml";
      };
    };
}
