{
  # 1. Flake Overlay: Exposes `pkgs.aorus-fan` to NixOS hosts
  flake.overlays.aorus-fan = _final: prev: {
    aorus-fan = prev.callPackage ./_package.nix { };
  };

  # 2. Optional NixOS Module: Installs `aorus-fan` and KEY_PROG2 hotkey listener
  flake.nixosModules.aorus-fan =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.hardware.aorus-fan;
    in
    {
      options.hardware.aorus-fan = {
        enable = lib.mkEnableOption "AORUS laptop fan, thermal target, and charging controller";

        hotkeyListener.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run a systemd evdev listener for KEY_PROG2 (XF86Launch2) to toggle fan profiles.";
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ pkgs.aorus-fan ];

        systemd.services.aorus-fan-hotkey = lib.mkIf cfg.hotkeyListener.enable {
          description = "AORUS KEY_PROG2 (XF86Launch2) fan profile toggle listener";
          wantedBy = [ "multi-user.target" ];
          after = [ "systemd-modules-load.service" ];
          serviceConfig = {
            ExecStart = "${lib.getExe' pkgs.aorus-fan "aorus-fan-hotkey"}";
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
