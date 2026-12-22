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
  flake.wrappers.aorus-fan =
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
          tomlFormat.generate "aorus-fan.toml" cleanedSettings
        else
          null;
    in
    {
      imports = [ wlib.modules.default ];

      options = {
        configFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Path to an existing TOML config file for aorus-fan (overrides settings).";
        };

        settings = lib.mkOption {
          default = { };
          description = "Typed declarative TOML configuration (with freeform fallback) passed to aorus-fan via --config.";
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

              monitor = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    poll_ms = lib.mkOption {
                      type = lib.types.nullOr (lib.types.ints.between 250 10000);
                      default = null;
                      description = "Sensor polling interval in milliseconds (250-10000).";
                    };
                    history_points = lib.mkOption {
                      type = lib.types.nullOr (lib.types.ints.between 20 600);
                      default = null;
                      description = "Number of chart samples retained in memory (20-600).";
                    };
                    default_view = lib.mkOption {
                      type = lib.types.nullOr (
                        lib.types.enum [
                          "monitor"
                          "curves"
                          "power"
                          "config"
                        ]
                      );
                      default = null;
                      description = "Initial TUI view.";
                    };
                  };
                };
              };

              thresholds = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    cpu_warn_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "CPU warning threshold in °C.";
                    };
                    cpu_hot_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "CPU hot threshold in °C.";
                    };
                    gpu_warn_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "GPU warning threshold in °C.";
                    };
                    gpu_hot_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "GPU hot threshold in °C.";
                    };
                    pch_warn_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "Intel PCH warning threshold in °C.";
                    };
                    pch_hot_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "Intel PCH hot threshold in °C.";
                    };
                    ssd_warn_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "NVMe / SATA SSD warning threshold in °C.";
                    };
                    ssd_hot_c = lib.mkOption {
                      type = lib.types.nullOr (lib.types.either lib.types.int lib.types.float);
                      default = null;
                      description = "NVMe / SATA SSD hot threshold in °C.";
                    };
                  };
                };
              };

              hotkey = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    mode = lib.mkOption {
                      type = lib.types.nullOr (lib.types.ints.between 0 5);
                      default = null;
                      description = "Fan mode applied by KEY_PROG2 (0=Normal..5=Fixed).";
                    };
                    custom_speed = lib.mkOption {
                      type = lib.types.nullOr (lib.types.ints.between 0 229);
                      default = null;
                      description = "Custom fan speed (0-229) for modes 4/5.";
                    };
                    quiet_thermal_target = lib.mkOption {
                      type = lib.types.nullOr lib.types.bool;
                      default = null;
                      description = "Toggle nv_thermal_target when switching to/from Silent mode.";
                    };
                  };
                };
              };

              battery = lib.mkOption {
                default = { };
                type = lib.types.submodule {
                  freeformType = tomlFormat.type;
                  options = {
                    charge_limit = lib.mkOption {
                      type = lib.types.nullOr (lib.types.ints.between 50 100);
                      default = null;
                      description = "Battery charge limit percentage (50-100).";
                    };
                    custom_mode = lib.mkOption {
                      type = lib.types.nullOr lib.types.bool;
                      default = null;
                      description = "Enable custom battery charging mode.";
                    };
                  };
                };
              };

              curves = lib.mkOption {
                type = lib.types.nullOr (
                  lib.types.listOf (
                    lib.types.submodule {
                      freeformType = tomlFormat.type;
                      options = {
                        name = lib.mkOption {
                          type = lib.types.str;
                          description = "Fan curve preset name.";
                        };
                        points = lib.mkOption {
                          type = lib.types.addCheck (lib.types.listOf (lib.types.listOf (lib.types.ints.between 0 255))) (
                            pts: builtins.length pts == 15 && builtins.all (p: builtins.length p == 2) pts
                          );
                          description = "Exactly 15 [temp_c, speed_0_to_255] control points.";
                        };
                      };
                    }
                  )
                );
                default = null;
                description = "15-point fan curve presets.";
              };
            };
          };
        };
      };

      config = {
        package = lib.mkDefault (pkgs.callPackage ./_package.nix { });

        constructFiles.aorusFanConfig = lib.mkIf (resolvedConfig != null) {
          relPath = "config.toml";
          content = builtins.readFile resolvedConfig;
        };

        flags."--config" = lib.mkIf (resolvedConfig != null) "${placeholder "out"}/config.toml";
      };
    };
}
