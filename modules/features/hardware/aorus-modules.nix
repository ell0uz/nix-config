{ inputs, ... }:
{
  flake.modules.nixos.aorus-modules =
    { config, lib, ... }:
    {
      imports = [
        inputs.self.nixosModules.aorus-mux
        inputs.self.nixosModules.aorus-fan
      ];

      config = lib.mkMerge [
        {
          nixpkgs.overlays = [
            inputs.self.overlays.aorus-laptop
            inputs.self.overlays.aorus-fan
            inputs.self.overlays.opengigabyte
          ];
        }

        (lib.mkIf (config.dendrix.hostname == "umbreon") {
          hardware.aorus-mux.enable = true;
          hardware.aorus-fan = {
            enable = true;
            defaultMode = "gaming";
            acMode = "gaming"; # or "gaming" / "normal"
            batteryMode = "silent";
            settings = {
              theme.preset = "auto";
            };
          };

          environment.persistence."/persist" = lib.mkIf config.dendrix.hasImpermanence {
            directories = [ "/etc/aorus-fan" ];
          };

          boot = {
            extraModulePackages = [
              config.boot.kernelPackages.aorus-laptop
              config.boot.kernelPackages.opengigabyte
            ];
            kernelModules = [
              "aorus-laptop"
              "gigabytekbd"
            ];
            blacklistedKernelModules = [ "asus_wmi" ];
          };

          services.udev.packages = [
            config.boot.kernelPackages.opengigabyte
          ];
        })
      ];
    };
}
