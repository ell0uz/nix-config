{
  # 1. Flake Overlay: Exposes `pkgs.aorus-fan` to NixOS hosts
  flake.overlays.aorus-fan = _final: prev: {
    aorus-fan = prev.callPackage ./_package.nix { };
  };

  # 2. Optional NixOS Module: Installs `aorus-fan`, defaults, and KEY_PROG2 hotkey listener
  flake.nixosModules.aorus-fan =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.hardware.aorus-fan;
      pkg = pkgs.callPackage ./_package.nix { };
      profileToInt = {
        normal = 0;
        silent = 1;
        gaming = 2;
        custom = 3;
        auto = 4;
        fixed = 5;
      };
    in
    {
      options.hardware.aorus-fan = {
        enable = lib.mkEnableOption "AORUS laptop fan, thermal target, and charging controller";

        hotkeyProfile = lib.mkOption {
          type = lib.types.enum [
            "normal"
            "silent"
            "gaming"
            "custom"
            "auto"
            "fixed"
          ];
          default = "fixed";
          description = "Fan profile toggled when KEY_PROG2 (XF86Launch2) is pressed.";
        };

        hotkeyCustomSpeed = lib.mkOption {
          type = lib.types.ints.between 0 229;
          default = 229;
          description = "Custom fan speed (0-229) applied when hotkeyProfile is auto or fixed.";
        };

        quietThermalTarget = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Automatically enable nv_thermal_target (~55C limit) in Silent mode and disable it outside Silent mode.";
        };

        hotkeyListener.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run a systemd evdev listener for KEY_PROG2 (XF86Launch2) to toggle fan profiles.";
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ pkg ];

        environment.etc."aorus-fan/defaults.env".text = ''
          HOTKEY_MODE=${toString profileToInt.${cfg.hotkeyProfile}}
          HOTKEY_CUSTOM_SPEED=${toString cfg.hotkeyCustomSpeed}
          QUIET_THERMAL_TARGET=${if cfg.quietThermalTarget then "1" else "0"}
        '';

        systemd.services.aorus-fan-hotkey = lib.mkIf cfg.hotkeyListener.enable {
          description = "AORUS KEY_PROG2 (XF86Launch2) fan profile toggle listener";
          wantedBy = [ "multi-user.target" ];
          after = [ "systemd-modules-load.service" ];
          serviceConfig = {
            ExecStart = "${pkg}/bin/aorus-fan-hotkey";
            Restart = "on-failure";
            RestartSec = "3s";
          };
        };
      };
    };

  # 3. PerSystem Package: Enables `nix build .#aorus-fan` and `nix run .#aorus-fan`
  perSystem = { pkgs, ... }: {
    packages.aorus-fan = pkgs.callPackage ./_package.nix { };
  };
}
