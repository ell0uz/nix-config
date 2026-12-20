{
  # 1. Flake Overlay: Exposes `pkgs.aorus-mux` to NixOS hosts
  flake.overlays.aorus-mux = _final: prev: {
    aorus-mux = prev.callPackage ./_package.nix { };
  };

  # 2. Optional NixOS Module: Enables `acpi_call` and installs `aorus-mux`
  flake.nixosModules.aorus-mux =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.hardware.aorus-mux;
      tomlFormat = pkgs.formats.toml { };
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
      cleanedSettings = stripNulls cfg.settings;
      resolvedConfig =
        if cfg.configFile != null then
          cfg.configFile
        else if cleanedSettings != { } then
          tomlFormat.generate "aorus-mux.toml" cleanedSettings
        else
          null;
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
    in
    {
      options.hardware.aorus-mux = {
        enable = lib.mkEnableOption "AORUS 15P KC GPU MUX switcher";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.callPackage ./_package.nix { };
          description = "The aorus-mux package to install.";
        };

        configFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          description = "Path to an existing TOML config file written to /etc/aorus-mux/config.toml (overrides settings).";
        };

        settings = lib.mkOption {
          type = settingsType;
          default = { };
          description = "Typed declarative TOML configuration (with freeform fallback) written to /etc/aorus-mux/config.toml.";
        };
      };

      config = lib.mkIf cfg.enable {
        boot.extraModulePackages = with config.boot.kernelPackages; [
          acpi_call
        ];
        boot.kernelModules = [ "acpi_call" ];

        environment.systemPackages = [ cfg.package ];

        environment.etc."aorus-mux/config.toml" = lib.mkIf (resolvedConfig != null) {
          source = resolvedConfig;
        };

        security.polkit.extraConfig = ''
          polkit.addRule(function(action, subject) {
            if (action.id == "org.aorus.mux.exec" && subject.isInGroup("wheel")) {
              return polkit.Result.AUTH_ADMIN_KEEP;
            }
          });
        '';
      };
    };

  # 3. PerSystem Package: Enables `nix build .#aorus-mux` and `nix run .#aorus-mux`
  perSystem = { pkgs, ... }: {
    packages.aorus-mux = pkgs.callPackage ./_package.nix { };
  };
}
