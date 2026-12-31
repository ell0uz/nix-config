{
  # 1. Flake Overlay: Exposes `pkgs.aorus-fan` to NixOS hosts
  flake.overlays.aorus-fan = _final: prev: {
    aorus-fan = prev.callPackage ./_package.nix { };
  };

  # 2. Optional NixOS Module: Installs `aorus-fan` and hardened KEY_PROG2 hotkey listener
  flake.nixosModules.aorus-fan =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.hardware.aorus-fan;
      tomlFormat = pkgs.formats.toml { };
      stripNulls = import ../../_lib/strip-nulls.nix lib;
      cleanedSettings = stripNulls cfg.settings;
      resolvedConfig =
        if cfg.configFile != null then
          cfg.configFile
        else if cleanedSettings != { } then
          tomlFormat.generate "aorus-fan.toml" cleanedSettings
        else
          null;
      fanModeType = lib.types.nullOr (
        lib.types.enum [
          "normal"
          "silent"
          "gaming"
          "custom"
          "auto"
          "fixed"
        ]
      );
      aorusFanBin = lib.getExe cfg.package;
      applyStartupScript = pkgs.writeShellScript "aorus-fan-apply" ''
        set -euo pipefail
        ac_online=""
        for supply in /sys/class/power_supply/*; do
          if [ -f "$supply/type" ] && [ "$(cat "$supply/type")" = "Mains" ] && [ -f "$supply/online" ]; then
            ac_online="$(cat "$supply/online")"
            break
          fi
        done

        if [ "$ac_online" = "1" ] && [ -n "${toString (cfg.acMode or "")}" ]; then
          exec ${aorusFanBin} set "${toString (cfg.acMode or "")}"
        elif [ "$ac_online" = "0" ] && [ -n "${toString (cfg.batteryMode or "")}" ]; then
          exec ${aorusFanBin} set "${toString (cfg.batteryMode or "")}"
        elif [ -n "${toString (cfg.defaultMode or "")}" ]; then
          exec ${aorusFanBin} set "${toString (cfg.defaultMode or "")}"
        fi
      '';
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
    in
    {
      options.hardware.aorus-fan = {
        enable = lib.mkEnableOption "AORUS laptop fan, thermal target, and charging controller";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.callPackage ./_package.nix { };
          description = "The aorus-fan package to install.";
        };

        configFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Path to an existing TOML config file written to /etc/aorus-fan/config.toml (overrides settings).";
        };

        settings = lib.mkOption {
          type = settingsType;
          default = { };
          description = "Typed declarative TOML configuration (with freeform fallback) written to /etc/aorus-fan/config.toml.";
        };

        defaultMode = lib.mkOption {
          type = fanModeType;
          default = null;
          description = "Fallback fan mode applied at boot and after resume when acMode/batteryMode are unset.";
        };

        acMode = lib.mkOption {
          type = fanModeType;
          default = null;
          description = "Fan mode applied automatically when AC power is connected.";
        };

        batteryMode = lib.mkOption {
          type = fanModeType;
          default = null;
          description = "Fan mode applied automatically when running on battery.";
        };
        hotkeyListener.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run a hardened systemd evdev listener for KEY_PROG2 (XF86Launch2) to toggle fan profiles.";
        };
      };
      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ cfg.package ];
        environment.etc."aorus-fan/config.toml" = lib.mkIf (resolvedConfig != null) {
          source = resolvedConfig;
        };
        security.polkit.extraConfig = ''
          polkit.addRule(function(action, subject) {
          if (action.id == "org.aorus.fan.exec" && subject.isInGroup("wheel")) {
          return polkit.Result.AUTH_ADMIN_KEEP;
          }
          });
        '';
        systemd.services.aorus-fan-apply =
          lib.mkIf (cfg.defaultMode != null || cfg.acMode != null || cfg.batteryMode != null)
            {
              description = "Apply AORUS fan profile on boot and resume";
              wantedBy = [
                "multi-user.target"
                "post-resume.target"
              ];
              after = [
                "systemd-modules-load.service"
                "post-resume.target"
              ];
              serviceConfig = {
                Type = "oneshot";
                ExecStart = applyStartupScript;
              };
            };
        services.udev.extraRules = lib.concatStringsSep "\n" (
          lib.optional (cfg.acMode != null) ''
            SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_ONLINE}=="1", RUN+="${aorusFanBin} set ${cfg.acMode}"
          ''
          ++ lib.optional (cfg.batteryMode != null) ''
            SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_ONLINE}=="0", RUN+="${aorusFanBin} set ${cfg.batteryMode}"
          ''
        );
        systemd.services.aorus-fan-hotkey = lib.mkIf cfg.hotkeyListener.enable {
          description = "AORUS KEY_PROG2 (XF86Launch2) fan profile toggle listener";
          wantedBy = [ "multi-user.target" ];
          after = [ "systemd-modules-load.service" ];
          serviceConfig = {
            ExecStart = "${lib.getExe' cfg.package "aorus-fan-hotkey"} ${aorusFanBin}";
            Restart = "on-failure";
            RestartSec = "3s";
            RuntimeDirectory = "aorus-fan";
            RuntimeDirectoryMode = "0755";
            ConfigurationDirectory = "aorus-fan";
            ConfigurationDirectoryMode = "0755";
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateNetwork = true;
            PrivateTmp = true;
            ProtectKernelTunables = false;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectControlGroups = true;
            ProtectClock = true;
            ProtectHostname = true;
            NoNewPrivileges = true;
            RestrictSUIDSGID = true;
            RestrictNamespaces = true;
            RestrictRealtime = true;
            RestrictAddressFamilies = [ "AF_UNIX" ];
            LockPersonality = true;
            MemoryDenyWriteExecute = true;
            CapabilityBoundingSet = [ ];
            SystemCallArchitectures = "native";
            ReadOnlyPaths = [
              "/dev/input"
              "-/etc/aorus-fan"
            ];
            ReadWritePaths = [
              "-/sys/devices/platform/aorus_laptop"
              "/run/aorus-fan"
            ];
          };
        };
      };
    };

  # 3. PerSystem Package: Enables nix build .#aorus-fan and nix run .#aorus-fan
  perSystem = { pkgs, ... }: {
    packages.aorus-fan = pkgs.callPackage ./_package.nix { };
  };
}
