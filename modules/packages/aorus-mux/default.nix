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
    {
      options.hardware.aorus-mux.enable = lib.mkEnableOption "AORUS 15P KC GPU MUX switcher";

      config = lib.mkIf config.hardware.aorus-mux.enable {
        boot.extraModulePackages = with config.boot.kernelPackages; [
          acpi_call
        ];
        boot.kernelModules = [ "acpi_call" ];

        environment.systemPackages = [
          (pkgs.callPackage ./_package.nix { })
        ];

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
